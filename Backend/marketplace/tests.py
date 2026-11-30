from django.contrib.auth import get_user_model
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APITestCase

from api.models import UserProfile
from .models import Product

User = get_user_model()

LIST_URL = reverse('product-list-create')
MY_PRODUCTS_URL = reverse('my-products')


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


def detail_url(product):
    return reverse('product-detail', args=[product.pk])


class ProductCreationTests(APITestCase):

    def setUp(self):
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


class ProductUpdateDeleteTests(APITestCase):

    def setUp(self):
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


class ProductBrowsingTests(APITestCase):

    def setUp(self):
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


class ProductFilteringAndPaginationTests(APITestCase):

    def setUp(self):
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


class MarketplaceAuthenticationTests(APITestCase):

    def setUp(self):
        farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.product = create_product(farmer)

    def test_unauthenticated_users_cannot_access_marketplace_apis(self):
        self.client.force_authenticate(user=None)

        for url in [LIST_URL, MY_PRODUCTS_URL, detail_url(self.product)]:
            with self.subTest(url=url):
                response = self.client.get(url)
                self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)
