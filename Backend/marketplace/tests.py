import shutil
import tempfile
from io import BytesIO
from pathlib import Path

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.files.uploadedfile import SimpleUploadedFile
from django.db import IntegrityError, transaction
from django.test import override_settings
from django.urls import reverse
from PIL import Image
from rest_framework import status
from rest_framework.test import APITestCase

from api.models import UserProfile
from .models import Product

User = get_user_model()

LIST_URL = reverse('product-list-create')
MY_PRODUCTS_URL = reverse('my-products')

PRODUCT_LIST_LIMIT = 60
PRODUCT_DETAIL_LIMIT = 60
PRODUCT_CREATE_LIMIT = 30


class MarketplaceAPITestCase(APITestCase):
    """Clear throttle counters so one test cannot exhaust another's quota."""

    def setUp(self):
        super().setUp()
        cache.clear()


def create_user(username, role, **profile_overrides):
    user = User.objects.create_user(
        username=username,
        email=f'{username}@example.com',
        password='StrongPass123!',
    )
    profile_data = {
        'role': role,
        'full_name': f'{username.title()} Person',
        'phone': '+12025550100',
        'address': '1 Example Road',
        'district': 'Central',
    }
    profile_data.update(profile_overrides)
    UserProfile.objects.create(user=user, **profile_data)
    return user


def product_payload(**overrides):
    data = {
        'name': 'Maize',
        'category': 'maize',
        'available_quantity': '100.00',
        'unit': 'kg',
        'price_per_unit': '250.00',
        'location': 'Northern Region',
        'description': 'Clean yellow maize available in bulk.',
    }
    data.update(overrides)
    return data


def create_product(farmer, **overrides):
    data = product_payload(**overrides)
    return Product.objects.create(farmer=farmer.profile, **data)


def product_image(name='produce.png'):
    buffer = BytesIO()
    Image.new('RGB', (4, 4), color='green').save(buffer, format='PNG')
    return SimpleUploadedFile(
        name,
        buffer.getvalue(),
        content_type='image/png',
    )


def detail_url(product):
    return reverse('product-detail', args=[product.pk])


class ProductCreationTests(MarketplaceAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)

    def test_farmer_can_create_product(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.post(LIST_URL, product_payload(), format='json')

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        product = Product.objects.get(name='Maize')
        self.assertEqual(product.farmer, self.farmer.profile)
        self.assertEqual(response.data['farmer'], self.farmer.profile.id)
        self.assertEqual(response.data['farmer_username'], 'farmer1')

    def test_business_cannot_create_product(self):
        self.client.force_authenticate(self.business)

        response = self.client.post(LIST_URL, product_payload(), format='json')

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertFalse(Product.objects.exists())

    def test_other_category_requires_custom_name(self):
        self.client.force_authenticate(self.farmer)

        missing = self.client.post(
            LIST_URL,
            product_payload(category='other', other_category=''),
            format='json',
        )
        self.assertEqual(missing.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('other_category', missing.data)

        created = self.client.post(
            LIST_URL,
            product_payload(category='other', other_category='Cassava'),
            format='json',
        )
        self.assertEqual(created.status_code, status.HTTP_201_CREATED, created.data)
        self.assertEqual(
            Product.objects.get(name='Maize').other_category, 'Cassava'
        )

    def test_farmer_can_create_product_with_custom_unit(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.post(
            LIST_URL,
            product_payload(unit='  crates  '),
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        self.assertEqual(response.data['unit'], 'crates')
        self.assertEqual(Product.objects.get(name='Maize').unit, 'crates')

    def test_non_positive_quantity_and_price_are_rejected(self):
        self.client.force_authenticate(self.farmer)

        for field in ['available_quantity', 'price_per_unit']:
            with self.subTest(field=field):
                payload = product_payload(**{field: '0.00'})
                response = self.client.post(LIST_URL, payload, format='json')

                self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
                self.assertIn(field, response.data)

    def test_farmer_cannot_choose_owner(self):
        other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.client.force_authenticate(self.farmer)

        response = self.client.post(
            LIST_URL,
            product_payload(farmer=other_farmer.profile.id),
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        self.assertEqual(Product.objects.get().farmer, self.farmer.profile)


class ProductUpdateDeleteTests(MarketplaceAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)

    def test_farmer_can_update_own_product(self):
        product = create_product(self.farmer)
        self.client.force_authenticate(self.farmer)

        response = self.client.patch(
            detail_url(product),
            {'name': 'Yellow Maize', 'price_per_unit': '300.00'},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        product.refresh_from_db()
        self.assertEqual(product.name, 'Yellow Maize')
        self.assertEqual(str(product.price_per_unit), '300.00')

    def test_farmer_cannot_update_another_farmers_product(self):
        product = create_product(self.other_farmer)
        self.client.force_authenticate(self.farmer)

        response = self.client.patch(
            detail_url(product), {'name': 'Stolen Maize'}, format='json'
        )

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        product.refresh_from_db()
        self.assertEqual(product.name, 'Maize')

    def test_farmer_can_delete_own_product(self):
        product = create_product(self.farmer)
        self.client.force_authenticate(self.farmer)

        response = self.client.delete(detail_url(product))

        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(Product.objects.filter(pk=product.pk).exists())

    def test_business_cannot_delete_product(self):
        product = create_product(self.farmer)
        self.client.force_authenticate(self.business)

        response = self.client.delete(detail_url(product))

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertTrue(Product.objects.filter(pk=product.pk).exists())

    def test_farmer_cannot_change_owner_on_update(self):
        product = create_product(self.farmer)
        self.client.force_authenticate(self.farmer)

        response = self.client.patch(
            detail_url(product),
            {'farmer': self.other_farmer.profile.id},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        product.refresh_from_db()
        self.assertEqual(product.farmer, self.farmer.profile)


class ProductImageUploadTests(MarketplaceAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.media_root = tempfile.mkdtemp()
        self.media_override = override_settings(MEDIA_ROOT=self.media_root)
        self.media_override.enable()
        self.addCleanup(self.media_override.disable)
        self.addCleanup(shutil.rmtree, self.media_root, True)

    def test_farmer_can_upload_product_image(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.post(
            LIST_URL,
            {**product_payload(), 'image': product_image()},
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        product = Product.objects.get(name='Maize')
        self.assertTrue(product.image.name.startswith('products/'))
        self.assertTrue(product.image.name.endswith('.png'))
        self.assertTrue(response.data['image'].endswith(product.image.name))

    def test_editing_without_image_preserves_existing_image(self):
        self.client.force_authenticate(self.farmer)
        created = self.client.post(
            LIST_URL,
            {**product_payload(), 'image': product_image()},
            format='multipart',
        )
        product = Product.objects.get(pk=created.data['id'])
        original_image = product.image.name

        response = self.client.patch(
            detail_url(product),
            {'name': 'Updated Maize'},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        product.refresh_from_db()
        self.assertEqual(product.image.name, original_image)

    def test_replacing_image_deletes_previous_file(self):
        self.client.force_authenticate(self.farmer)
        created = self.client.post(
            LIST_URL,
            {**product_payload(), 'image': product_image()},
            format='multipart',
        )
        product = Product.objects.get(pk=created.data['id'])
        original_image = product.image.name

        response = self.client.patch(
            detail_url(product),
            {'image': product_image('replacement.png')},
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        product.refresh_from_db()
        self.assertTrue(product.image.name.endswith('replacement.png'))
        self.assertTrue((Path(self.media_root) / product.image.name).exists())
        self.assertFalse((Path(self.media_root) / original_image).exists())

    def test_farmer_can_remove_existing_image(self):
        self.client.force_authenticate(self.farmer)
        created = self.client.post(
            LIST_URL,
            {**product_payload(), 'image': product_image()},
            format='multipart',
        )
        product = Product.objects.get(pk=created.data['id'])
        image_name = product.image.name

        response = self.client.patch(
            detail_url(product),
            {'remove_image': True},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        product.refresh_from_db()
        self.assertFalse(product.image)
        self.assertFalse((Path(self.media_root) / image_name).exists())

    def test_unsupported_image_extension_is_rejected(self):
        self.client.force_authenticate(self.farmer)
        image = SimpleUploadedFile(
            'produce.gif',
            product_image().read(),
            content_type='image/png',
        )

        response = self.client.post(
            LIST_URL,
            {**product_payload(), 'image': image},
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('image', response.data)


class ProductBrowsingTests(MarketplaceAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user(
            'farmer1',
            UserProfile.ROLE_FARMER,
            full_name='Kwame Farmer',
            phone='+12025550111',
            address='12 Farm Road',
            district='Northern',
        )
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)

        self.maize = create_product(
            self.farmer,
            name='Yellow Maize',
            category='maize',
            location='Northern Region',
        )
        self.rice = create_product(
            self.other_farmer,
            name='Parboiled Rice',
            category='rice',
            location='Southern Region',
        )
        self.wheat = create_product(
            self.farmer,
            name='Hard Wheat',
            category='wheat',
            location='Northern Region',
        )
        self.inactive = create_product(
            self.other_farmer,
            name='Old Maize',
            category='maize',
            location='Northern Region',
            is_active=False,
        )

    def test_businesses_can_browse_active_products(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(LIST_URL)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item['id'] for item in response.data['results']}
        self.assertIn(self.maize.id, ids)
        self.assertIn(self.rice.id, ids)
        self.assertIn(self.wheat.id, ids)
        self.assertNotIn(self.inactive.id, ids)

    def test_inactive_products_hidden_from_business(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(detail_url(self.inactive))

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_farmer_can_view_own_inactive_product_detail(self):
        own_inactive = create_product(self.farmer, is_active=False)
        self.client.force_authenticate(self.farmer)

        response = self.client.get(detail_url(own_inactive))

        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_farmers_can_see_own_inactive_products_in_my_products(self):
        own_inactive = create_product(self.farmer, is_active=False)
        self.client.force_authenticate(self.farmer)

        response = self.client.get(MY_PRODUCTS_URL)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item['id'] for item in response.data}
        self.assertIn(own_inactive.id, ids)
        self.assertIn(self.maize.id, ids)
        self.assertNotIn(self.rice.id, ids)
        self.assertNotIn(self.inactive.id, ids)

    def test_business_cannot_access_my_products(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(MY_PRODUCTS_URL)

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_search_by_name_works(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(f'{LIST_URL}?search=maize')

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item['id'] for item in response.data['results']}
        self.assertEqual(ids, {self.maize.id})

    def test_category_filter_works(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(f'{LIST_URL}?category=rice')

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item['id'] for item in response.data['results']}
        self.assertEqual(ids, {self.rice.id})

    def test_location_filter_works(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(f'{LIST_URL}?location=northern')

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item['id'] for item in response.data['results']}
        self.assertEqual(ids, {self.maize.id, self.wheat.id})

    def test_combined_filters_work(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(f'{LIST_URL}?category=wheat&location=northern')

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item['id'] for item in response.data['results']}
        self.assertEqual(ids, {self.wheat.id})

    def test_product_details_include_farmer_information(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(detail_url(self.maize))

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        farmer_info = response.data['farmer_info']
        self.assertEqual(farmer_info['username'], 'farmer1')
        self.assertEqual(farmer_info['full_name'], 'Kwame Farmer')
        self.assertEqual(farmer_info['phone'], '+12025550111')
        self.assertEqual(farmer_info['address'], '12 Farm Road')
        self.assertEqual(farmer_info['district'], 'Northern')


class ProductFilteringAndPaginationTests(MarketplaceAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)

        self.low = create_product(
            self.farmer,
            name='Low Price Wheat',
            category='wheat',
            location='Northern Region',
            price_per_unit='50.00',
            available_quantity='10.00',
        )
        self.mid = create_product(
            self.farmer,
            name='Mid Price Rice',
            category='rice',
            location='Southern Region',
            price_per_unit='100.00',
            available_quantity='50.00',
        )
        self.high = create_product(
            self.farmer,
            name='High Price Maize',
            category='maize',
            location='Northern Region',
            price_per_unit='200.00',
            available_quantity='100.00',
        )

    def result_ids(self, response):
        return {item['id'] for item in response.data['results']}

    def bulk_products(self, count):
        return Product.objects.bulk_create(
            [
                Product(
                    farmer=self.farmer.profile,
                    name=f'Bulk Product {index}',
                    category='maize',
                    available_quantity='10.00',
                    unit='kg',
                    price_per_unit='25.00',
                    location='Northern Region',
                )
                for index in range(count)
            ]
        )

    def test_price_range_filters_products(self):
        self.client.force_authenticate(self.business)

        minimum = self.client.get(LIST_URL, {'min_price': '100'})
        self.assertEqual(minimum.status_code, status.HTTP_200_OK)
        self.assertEqual(self.result_ids(minimum), {self.mid.id, self.high.id})

        maximum = self.client.get(LIST_URL, {'max_price': '100'})
        self.assertEqual(maximum.status_code, status.HTTP_200_OK)
        self.assertEqual(self.result_ids(maximum), {self.low.id, self.mid.id})

        exact = self.client.get(
            LIST_URL, {'min_price': '100', 'max_price': '100'}
        )
        self.assertEqual(exact.status_code, status.HTTP_200_OK)
        self.assertEqual(self.result_ids(exact), {self.mid.id})

    def test_available_quantity_filters_products(self):
        self.client.force_authenticate(self.business)

        minimum = self.client.get(LIST_URL, {'min_quantity': '50'})
        self.assertEqual(minimum.status_code, status.HTTP_200_OK)
        self.assertEqual(self.result_ids(minimum), {self.mid.id, self.high.id})

        maximum = self.client.get(LIST_URL, {'max_quantity': '10'})
        self.assertEqual(maximum.status_code, status.HTTP_200_OK)
        self.assertEqual(self.result_ids(maximum), {self.low.id})

        aliases = self.client.get(
            LIST_URL,
            {'min_available_quantity': '50', 'max_available_quantity': '100'},
        )
        self.assertEqual(aliases.status_code, status.HTTP_200_OK)
        self.assertEqual(self.result_ids(aliases), {self.mid.id, self.high.id})

    def test_invalid_list_query_parameters_return_clear_errors(self):
        self.client.force_authenticate(self.business)

        cases = [
            ({'min_price': 'abc'}, 'min_price'),
            ({'max_quantity': '-1'}, 'max_quantity'),
            ({'min_price': '200', 'max_price': '100'}, 'min_price'),
            ({'category': 'invalid'}, 'category'),
            ({'unknown_filter': 'x'}, 'query_params'),
            (
                {
                    'min_quantity': '50',
                    'min_available_quantity': '60',
                },
                'min_quantity',
            ),
            ({'page': 'abc'}, 'page'),
            ({'page_size': '0'}, 'page_size'),
        ]

        for params, error_key in cases:
            with self.subTest(params=params):
                response = self.client.get(LIST_URL, params)
                self.assertEqual(
                    response.status_code,
                    status.HTTP_400_BAD_REQUEST,
                    response.data,
                )
                self.assertIn(error_key, response.data)

    def test_product_list_is_paginated_with_default_and_custom_page_sizes(self):
        self.bulk_products(25)
        self.client.force_authenticate(self.business)

        first_page = self.client.get(LIST_URL)
        self.assertEqual(first_page.status_code, status.HTTP_200_OK)
        self.assertEqual(first_page.data['count'], 28)
        self.assertEqual(len(first_page.data['results']), 20)
        self.assertIsNotNone(first_page.data['next'])
        self.assertIsNone(first_page.data['previous'])

        second_page = self.client.get(LIST_URL, {'page': 2})
        self.assertEqual(second_page.status_code, status.HTTP_200_OK)
        self.assertEqual(len(second_page.data['results']), 8)
        self.assertIsNotNone(second_page.data['previous'])

        custom_page = self.client.get(LIST_URL, {'page_size': 5})
        self.assertEqual(custom_page.status_code, status.HTTP_200_OK)
        self.assertEqual(custom_page.data['count'], 28)
        self.assertEqual(len(custom_page.data['results']), 5)

    def test_page_size_is_capped_at_maximum(self):
        self.bulk_products(101)
        self.client.force_authenticate(self.business)

        response = self.client.get(LIST_URL, {'page_size': '1000'})

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['count'], 104)
        self.assertEqual(len(response.data['results']), 100)

    def test_role_permissions_are_preserved_for_filtered_paginated_list(self):
        for user in [self.farmer, self.business]:
            with self.subTest(username=user.username):
                self.client.force_authenticate(user)

                response = self.client.get(
                    LIST_URL, {'category': 'wheat', 'page_size': '1'}
                )

                self.assertEqual(response.status_code, status.HTTP_200_OK)
                self.assertEqual(response.data['count'], 1)
                self.assertEqual(self.result_ids(response), {self.low.id})

        self.client.force_authenticate(user=None)
        response = self.client.get(LIST_URL, {'page_size': '1'})
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class MarketplaceAuthenticationTests(MarketplaceAPITestCase):

    def setUp(self):
        super().setUp()
        farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.product = create_product(farmer)

    def test_unauthenticated_users_cannot_access_marketplace_apis(self):
        self.client.force_authenticate(user=None)

        for url in [LIST_URL, MY_PRODUCTS_URL, detail_url(self.product)]:
            with self.subTest(url=url):
                response = self.client.get(url)
                self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class ProductDatabaseConstraintTests(MarketplaceAPITestCase):
    """Database constraints protect against invalid direct ORM writes."""

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)

    def assert_create_rejected(self, **overrides):
        with self.assertRaises(IntegrityError):
            with transaction.atomic():
                create_product(self.farmer, **overrides)

    def test_database_rejects_non_positive_available_quantity(self):
        for value in ['0.00', '-1.00']:
            with self.subTest(value=value):
                self.assert_create_rejected(available_quantity=value)

    def test_database_rejects_non_positive_price_per_unit(self):
        for value in ['0.00', '-1.00']:
            with self.subTest(value=value):
                self.assert_create_rejected(price_per_unit=value)

    def test_database_rejects_bulk_created_invalid_product(self):
        with self.assertRaises(IntegrityError):
            with transaction.atomic():
                Product.objects.bulk_create(
                    [
                        Product(
                            farmer=self.farmer.profile,
                            name='Bulk Invalid Product',
                            category='maize',
                            available_quantity='10.00',
                            unit='kg',
                            price_per_unit='0.00',
                            location='Northern Region',
                        )
                    ]
                )

    def test_database_requires_other_category_when_category_is_other(self):
        self.assert_create_rejected(category='other', other_category='')

    def test_database_rejects_other_category_for_regular_category(self):
        self.assert_create_rejected(category='maize', other_category='Cassava')

    def test_database_accepts_valid_other_category_product(self):
        product = create_product(
            self.farmer,
            category='other',
            other_category='Cassava',
        )

        self.assertTrue(Product.objects.filter(pk=product.pk).exists())


class MarketplaceNumericValidationTests(MarketplaceAPITestCase):
    """Strict bounds and formats for numeric marketplace filters."""

    NUMERIC_FIELDS = (
        'min_price',
        'max_price',
        'min_quantity',
        'max_quantity',
        'min_available_quantity',
        'max_available_quantity',
    )

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.maize = create_product(
            self.farmer,
            name='Validation Maize',
            price_per_unit='100.00',
            available_quantity='50.00',
        )
        self.rice = create_product(
            self.farmer,
            name='Validation Rice',
            category='rice',
            price_per_unit='200.00',
            available_quantity='100.00',
        )
        self.client.force_authenticate(self.business)

    def assert_invalid(self, field, value):
        response = self.client.get(LIST_URL, {field: value})
        self.assertEqual(
            response.status_code,
            status.HTTP_400_BAD_REQUEST,
            response.data,
        )
        self.assertIn(field, response.data)
        return response

    def result_ids(self, response):
        return {item['id'] for item in response.data['results']}

    def test_valid_numeric_bounds_and_formats_are_accepted(self):
        cases = [
            {'min_price': '0', 'max_price': '9999999999.99'},
            {'min_quantity': '0', 'max_quantity': '999999999999.99'},
            {
                'min_available_quantity': '0.01',
                'max_available_quantity': '999999999999.99',
            },
            {'min_price': '1e2', 'max_quantity': '1E2'},
            {'min_price': '1.230', 'max_quantity': '0.010'},
            {
                'min_quantity': '50',
                'min_available_quantity': '50',
                'max_quantity': '100',
                'max_available_quantity': '100',
            },
        ]

        for params in cases:
            with self.subTest(params=params):
                response = self.client.get(LIST_URL, params)
                self.assertEqual(
                    response.status_code,
                    status.HTTP_200_OK,
                    response.data,
                )

    def test_malformed_numeric_inputs_are_rejected(self):
        malformed_values = [
            'abc',
            '1,000',
            '1_000',
            '1.2.3',
            '--1',
            '1e',
            'e5',
            '0x10',
            '١٢٣',
        ]

        for field in self.NUMERIC_FIELDS:
            for value in malformed_values:
                with self.subTest(field=field, value=value):
                    self.assert_invalid(field, value)

    def test_nan_and_infinity_are_rejected(self):
        non_finite_values = [
            'NaN',
            'nan',
            'sNaN',
            'Infinity',
            'inf',
            '-Infinity',
        ]

        for field in self.NUMERIC_FIELDS:
            for value in non_finite_values:
                with self.subTest(field=field, value=value):
                    self.assert_invalid(field, value)

    def test_negative_values_are_rejected(self):
        for field in self.NUMERIC_FIELDS:
            for value in ['-0.01', '-1', '-9999999999.99']:
                with self.subTest(field=field, value=value):
                    self.assert_invalid(field, value)

    def test_excessively_long_values_are_rejected(self):
        for field in self.NUMERIC_FIELDS:
            for value in ['9' * 100, '1' + '0' * 100]:
                with self.subTest(field=field, length=len(value)):
                    response = self.assert_invalid(field, value)
                    self.assertIn('at most', str(response.data[field]))

    def test_values_above_model_maximum_are_rejected(self):
        cases = [
            ('min_price', '10000000000'),
            ('max_price', '10000000000'),
            ('min_quantity', '1000000000000'),
            ('max_quantity', '1000000000000'),
            ('min_available_quantity', '1000000000000'),
            ('max_available_quantity', '1000000000000'),
        ]

        for field, value in cases:
            with self.subTest(field=field, value=value):
                response = self.assert_invalid(field, value)
                self.assertIn('less than or equal', str(response.data[field]))

    def test_excessive_exponents_are_rejected(self):
        for field in self.NUMERIC_FIELDS:
            for value in ['1e1000000', '1e-100', '1e99999999999999999999']:
                with self.subTest(field=field, value=value):
                    self.assert_invalid(field, value)

    def test_too_many_decimal_places_are_rejected(self):
        for field in self.NUMERIC_FIELDS:
            for value in ['1.234', '1.999']:
                with self.subTest(field=field, value=value):
                    response = self.assert_invalid(field, value)
                    self.assertIn(
                        'decimal places',
                        str(response.data[field]),
                    )

    def test_conflicting_min_and_max_values_are_rejected(self):
        cases = [
            ({'min_price': '200', 'max_price': '100'}, 'min_price'),
            ({'min_quantity': '100', 'max_quantity': '50'}, 'min_quantity'),
            (
                {
                    'min_available_quantity': '100',
                    'max_available_quantity': '50',
                },
                'min_quantity',
            ),
            (
                {
                    'min_quantity': '50',
                    'min_available_quantity': '60',
                },
                'min_quantity',
            ),
            (
                {
                    'max_quantity': '100',
                    'max_available_quantity': '90',
                },
                'max_quantity',
            ),
        ]

        for params, error_field in cases:
            with self.subTest(params=params):
                response = self.client.get(LIST_URL, params)
                self.assertEqual(
                    response.status_code,
                    status.HTTP_400_BAD_REQUEST,
                    response.data,
                )
                self.assertIn(error_field, response.data)

    def test_whitespace_only_search_is_ignored(self):
        unfiltered = self.client.get(LIST_URL)
        whitespace = self.client.get(LIST_URL, {'search': '   '})
        empty = self.client.get(LIST_URL, {'search': ''})

        self.assertEqual(whitespace.status_code, status.HTTP_200_OK)
        self.assertEqual(empty.status_code, status.HTTP_200_OK)
        expected_ids = self.result_ids(unfiltered)
        self.assertEqual(self.result_ids(whitespace), expected_ids)
        self.assertEqual(self.result_ids(empty), expected_ids)

    def test_search_input_is_trimmed(self):
        response = self.client.get(
            LIST_URL,
            {'search': '  validation maize  '},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(self.result_ids(response), {self.maize.id})


class ProductFarmerInfoPrivacyTests(MarketplaceAPITestCase):
    """Farmer contact details are only visible to authorised viewers."""

    def setUp(self):
        super().setUp()
        self.farmer = create_user(
            'farmer1',
            UserProfile.ROLE_FARMER,
            full_name='Kwame Farmer',
            phone='+12025550111',
            address='12 Farm Road',
            district='Northern',
        )
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.product = create_product(self.farmer, name='Protected Maize')

    def test_business_can_view_farmer_contact_details(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(detail_url(self.product))

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        farmer_info = response.data['farmer_info']
        self.assertEqual(farmer_info['id'], self.farmer.profile.id)
        self.assertEqual(farmer_info['username'], 'farmer1')
        self.assertEqual(farmer_info['full_name'], 'Kwame Farmer')
        self.assertEqual(farmer_info['phone'], '+12025550111')
        self.assertEqual(farmer_info['address'], '12 Farm Road')
        self.assertEqual(farmer_info['district'], 'Northern')

    def test_other_farmer_cannot_view_private_contact_details(self):
        self.client.force_authenticate(self.other_farmer)

        response = self.client.get(detail_url(self.product))

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        farmer_info = response.data['farmer_info']
        self.assertEqual(farmer_info['id'], self.farmer.profile.id)
        self.assertEqual(farmer_info['username'], 'farmer1')
        self.assertEqual(farmer_info['district'], 'Northern')
        for field in ['full_name', 'phone', 'address']:
            with self.subTest(field=field):
                self.assertNotIn(field, farmer_info)

    def test_owner_can_view_own_contact_details(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.get(detail_url(self.product))

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        farmer_info = response.data['farmer_info']
        self.assertEqual(farmer_info['full_name'], 'Kwame Farmer')
        self.assertEqual(farmer_info['phone'], '+12025550111')
        self.assertEqual(farmer_info['address'], '12 Farm Road')

    def test_product_list_does_not_expose_contact_details(self):
        for viewer in [self.business, self.other_farmer]:
            with self.subTest(viewer=viewer.username):
                self.client.force_authenticate(viewer)
                response = self.client.get(LIST_URL)

                self.assertEqual(response.status_code, status.HTTP_200_OK)
                self.assertTrue(response.data['results'])
                for item in response.data['results']:
                    with self.subTest(product=item['id']):
                        self.assertNotIn('farmer_info', item)
                        self.assertNotIn('full_name', item)
                        self.assertNotIn('phone', item)
                        self.assertNotIn('address', item)
                        self.assertNotIn('+12025550111', str(item))
                        self.assertNotIn('12 Farm Road', str(item))

    def test_unauthenticated_users_cannot_access_private_farmer_details(self):
        for url in [LIST_URL, detail_url(self.product)]:
            with self.subTest(url=url):
                self.client.force_authenticate(user=None)
                response = self.client.get(url)

                self.assertEqual(
                    response.status_code,
                    status.HTTP_401_UNAUTHORIZED,
                )
                self.assertNotIn('+12025550111', str(response.data))
                self.assertNotIn('12 Farm Road', str(response.data))

    def test_inactive_product_does_not_leak_contact_details(self):
        inactive = create_product(self.farmer, name='Hidden Maize', is_active=False)

        for viewer in [self.other_farmer, self.business]:
            with self.subTest(viewer=viewer.username):
                self.client.force_authenticate(viewer)
                response = self.client.get(detail_url(inactive))
                self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
                self.assertNotIn('farmer_info', response.data)


class MarketplaceThrottlingTests(MarketplaceAPITestCase):
    """Marketplace endpoints enforce independent, per-user throttles."""

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.product = create_product(self.farmer)

    def test_product_list_is_throttled_per_user(self):
        self.client.force_authenticate(self.business)

        for _ in range(PRODUCT_LIST_LIMIT):
            response = self.client.get(LIST_URL)
            self.assertEqual(response.status_code, status.HTTP_200_OK)

        throttled = self.client.get(LIST_URL)
        self.assertEqual(
            throttled.status_code, status.HTTP_429_TOO_MANY_REQUESTS
        )
        self.assertIn('detail', throttled.data)

        # Other users have their own quota.
        other_business = create_user('business2', UserProfile.ROLE_BUSINESS)
        self.client.force_authenticate(other_business)
        self.assertEqual(
            self.client.get(LIST_URL).status_code, status.HTTP_200_OK
        )

        # The detail scope is independent from the list scope.
        self.assertEqual(
            self.client.get(detail_url(self.product)).status_code,
            status.HTTP_200_OK,
        )

    def test_product_detail_is_throttled_per_user(self):
        self.client.force_authenticate(self.business)

        for _ in range(PRODUCT_DETAIL_LIMIT):
            response = self.client.get(detail_url(self.product))
            self.assertEqual(response.status_code, status.HTTP_200_OK)

        throttled = self.client.get(detail_url(self.product))
        self.assertEqual(
            throttled.status_code, status.HTTP_429_TOO_MANY_REQUESTS
        )
        self.assertIn('detail', throttled.data)

        # The list scope is independent from the detail scope.
        self.assertEqual(
            self.client.get(LIST_URL).status_code, status.HTTP_200_OK
        )

    def test_product_creation_is_throttled_per_farmer(self):
        self.client.force_authenticate(self.farmer)

        for index in range(PRODUCT_CREATE_LIMIT):
            response = self.client.post(
                LIST_URL,
                product_payload(name=f'Throttle Product {index}'),
                format='json',
            )
            self.assertEqual(
                response.status_code, status.HTTP_201_CREATED, response.data
            )

        throttled = self.client.post(
            LIST_URL,
            product_payload(name='Throttled Product'),
            format='json',
        )
        self.assertEqual(
            throttled.status_code, status.HTTP_429_TOO_MANY_REQUESTS
        )
        self.assertIn('detail', throttled.data)
        self.assertEqual(
            Product.objects.filter(name='Throttled Product').count(), 0
        )

        # Read scopes remain available after the creation quota is exhausted.
        self.assertEqual(
            self.client.get(LIST_URL).status_code, status.HTTP_200_OK
        )
        self.assertEqual(
            self.client.get(detail_url(self.product)).status_code,
            status.HTTP_200_OK,
        )

        # Other farmers have their own creation quota.
        other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.client.force_authenticate(other_farmer)
        self.assertEqual(
            self.client.post(
                LIST_URL,
                product_payload(name='Other Farmer Product'),
                format='json',
            ).status_code,
            status.HTTP_201_CREATED,
        )
