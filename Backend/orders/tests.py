from decimal import Decimal

from django.contrib.auth import get_user_model
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APITestCase

from api.models import UserProfile
from marketplace.models import Product
from .models import Order, OrderStatus

User = get_user_model()

PASSWORD = 'StrongPass123!'

CREATE_URL = reverse('order-create')
MY_ORDERS_URL = reverse('order-my-orders')
INCOMING_URL = reverse('order-incoming')


def create_user(username, role, **profile_overrides):
    user = User.objects.create_user(
        username=username,
        email=f'{username}@example.com',
        password=PASSWORD,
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


def create_product(farmer, **overrides):
    data = {
        'name': 'Maize',
        'category': 'maize',
        'available_quantity': '100.00',
        'unit': 'kg',
        'price_per_unit': '250.00',
        'location': 'Northern Region',
        'description': 'Clean yellow maize.',
        'is_active': True,
    }
    data.update(overrides)
    return Product.objects.create(farmer=farmer.profile, **data)


def order_payload(product, **overrides):
    data = {
        'product': product.pk,
        'quantity': '10.00',
        'note': 'Please deliver next week.',
    }
    data.update(overrides)
    return data


def create_order(buyer, product, **overrides):
    quantity = Decimal(str(overrides.pop('quantity', '10.00')))
    return Order.objects.create(
        buyer=buyer.profile,
        product=product,
        quantity=quantity,
        unit=product.unit,
        unit_price=product.price_per_unit,
        **overrides,
    )


def detail_url(order):
    return reverse('order-detail', args=[order.pk])


def action_url(order, action):
    return reverse(f'order-{action}', args=[order.pk])


class OrderCreationTests(APITestCase):

    def setUp(self):
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.other_business = create_user('business2', UserProfile.ROLE_BUSINESS)
        self.product = create_product(self.farmer)

    def test_business_can_create_order_with_server_calculated_values(self):
        self.client.force_authenticate(self.business)

        response = self.client.post(
            CREATE_URL, order_payload(self.product), format='json'
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        order = Order.objects.get()
        self.assertEqual(order.buyer, self.business.profile)
        self.assertEqual(order.product, self.product)
        self.assertEqual(order.quantity, Decimal('10.00'))
        self.assertEqual(order.unit, 'kg')
        self.assertEqual(order.unit_price, Decimal('250.00'))
        self.assertEqual(order.total_price, Decimal('2500.00'))
        self.assertEqual(order.status, OrderStatus.PENDING)
        self.assertEqual(order.note, 'Please deliver next week.')

        # Placing an order must not reduce stock.
        self.product.refresh_from_db()
        self.assertEqual(self.product.available_quantity, Decimal('100.00'))

        self.assertEqual(response.data['buyer'], self.business.profile.id)
        self.assertEqual(response.data['farmer'], self.farmer.profile.id)
        self.assertEqual(response.data['status'], OrderStatus.PENDING)
        self.assertEqual(Decimal(response.data['total_price']), Decimal('2500.00'))

    def test_farmer_cannot_create_order(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.post(
            CREATE_URL, order_payload(self.product), format='json'
        )

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertFalse(Order.objects.exists())

    def test_quantity_cannot_exceed_available_stock(self):
        self.client.force_authenticate(self.business)

        response = self.client.post(
            CREATE_URL,
            order_payload(self.product, quantity='100.01'),
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('quantity', response.data)
        self.assertFalse(Order.objects.exists())

    def test_non_positive_quantity_is_rejected(self):
        self.client.force_authenticate(self.business)

        for quantity in ['0.00', '-1.00']:
            with self.subTest(quantity=quantity):
                response = self.client.post(
                    CREATE_URL,
                    order_payload(self.product, quantity=quantity),
                    format='json',
                )
                self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
                self.assertIn('quantity', response.data)

    def test_inactive_product_cannot_be_ordered(self):
        self.product.is_active = False
        self.product.save()
        self.client.force_authenticate(self.business)

        response = self.client.post(
            CREATE_URL, order_payload(self.product), format='json'
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('product', response.data)
        self.assertFalse(Order.objects.exists())

    def test_client_cannot_override_server_controlled_fields(self):
        self.client.force_authenticate(self.business)

        response = self.client.post(
            CREATE_URL,
            order_payload(
                self.product,
                buyer=self.other_business.profile.id,
                farmer=self.other_farmer.profile.id,
                unit_price='1.00',
                total_price='1.00',
                status=OrderStatus.COMPLETED,
                unit='ton',
            ),
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        order = Order.objects.get()
        self.assertEqual(order.buyer, self.business.profile)
        self.assertEqual(order.unit_price, Decimal('250.00'))
        self.assertEqual(order.total_price, Decimal('2500.00'))
        self.assertEqual(order.status, OrderStatus.PENDING)
        self.assertEqual(order.unit, 'kg')
        self.assertEqual(order.product.farmer, self.farmer.profile)

    def test_unauthenticated_user_cannot_create_order(self):
        response = self.client.post(
            CREATE_URL, order_payload(self.product), format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class OrderListingTests(APITestCase):

    def setUp(self):
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.other_business = create_user('business2', UserProfile.ROLE_BUSINESS)

        self.product = create_product(self.farmer)
        self.other_product = create_product(self.other_farmer)
        self.order = create_order(self.business, self.product)
        self.other_order = create_order(
            self.other_business, self.other_product, status=OrderStatus.ACCEPTED
        )

    def test_business_sees_only_own_orders(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(MY_ORDERS_URL)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item['id'] for item in response.data}
        self.assertEqual(ids, {self.order.pk})
        self.assertNotIn(self.other_order.pk, ids)

    def test_business_can_filter_own_orders_by_status(self):
        create_order(
            self.business, self.product, status=OrderStatus.ACCEPTED
        )
        self.client.force_authenticate(self.business)

        response = self.client.get(
            f'{MY_ORDERS_URL}?status={OrderStatus.PENDING}'
        )

        ids = {item['id'] for item in response.data}
        self.assertEqual(ids, {self.order.pk})

    def test_invalid_status_filter_is_rejected(self):
        self.client.force_authenticate(self.business)
        response = self.client.get(f'{MY_ORDERS_URL}?status=not-a-status')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('status', response.data)

        self.client.force_authenticate(self.farmer)
        response = self.client.get(f'{INCOMING_URL}?status=not-a-status')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('status', response.data)

    def test_farmer_sees_only_orders_for_own_products(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.get(INCOMING_URL)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        ids = {item['id'] for item in response.data}
        self.assertEqual(ids, {self.order.pk})
        self.assertNotIn(self.other_order.pk, ids)

    def test_farmer_can_filter_incoming_orders_by_status(self):
        create_order(
            self.business, self.product, status=OrderStatus.REJECTED
        )
        self.client.force_authenticate(self.farmer)

        response = self.client.get(
            f'{INCOMING_URL}?status={OrderStatus.PENDING}'
        )

        ids = {item['id'] for item in response.data}
        self.assertEqual(ids, {self.order.pk})

    def test_role_specific_list_permissions(self):
        self.client.force_authenticate(self.business)
        self.assertEqual(
            self.client.get(INCOMING_URL).status_code,
            status.HTTP_403_FORBIDDEN,
        )

        self.client.force_authenticate(self.farmer)
        self.assertEqual(
            self.client.get(MY_ORDERS_URL).status_code,
            status.HTTP_403_FORBIDDEN,
        )

    def test_buyer_and_owning_farmer_can_view_detail(self):
        for user in [self.business, self.farmer]:
            with self.subTest(user=user.username):
                self.client.force_authenticate(user)
                response = self.client.get(detail_url(self.order))
                self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_unrelated_users_cannot_view_detail(self):
        for user in [self.other_business, self.other_farmer]:
            with self.subTest(user=user.username):
                self.client.force_authenticate(user)
                response = self.client.get(detail_url(self.order))
                self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_unauthenticated_users_cannot_list_or_view_orders(self):
        self.client.force_authenticate(user=None)
        for url in [MY_ORDERS_URL, INCOMING_URL, detail_url(self.order)]:
            with self.subTest(url=url):
                self.assertEqual(
                    self.client.get(url).status_code,
                    status.HTTP_401_UNAUTHORIZED,
                )


class OrderStatusTransitionTests(APITestCase):

    def setUp(self):
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.other_business = create_user('business2', UserProfile.ROLE_BUSINESS)
        self.product = create_product(self.farmer)

    def test_farmer_accepts_pending_order_and_stock_is_reduced(self):
        order = create_order(self.business, self.product, quantity='25.00')
        self.client.force_authenticate(self.farmer)

        response = self.client.post(action_url(order, 'accept'))

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        order.refresh_from_db()
        self.product.refresh_from_db()
        self.assertEqual(order.status, OrderStatus.ACCEPTED)
        self.assertIsNotNone(order.decided_at)
        self.assertEqual(self.product.available_quantity, Decimal('75.00'))

    def test_rejected_order_does_not_reduce_stock(self):
        order = create_order(self.business, self.product, quantity='25.00')
        self.client.force_authenticate(self.farmer)

        response = self.client.post(action_url(order, 'reject'))

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        order.refresh_from_db()
        self.product.refresh_from_db()
        self.assertEqual(order.status, OrderStatus.REJECTED)
        self.assertEqual(self.product.available_quantity, Decimal('100.00'))

    def test_business_cancels_pending_order_and_stock_is_unchanged(self):
        order = create_order(self.business, self.product, quantity='25.00')
        self.client.force_authenticate(self.business)

        response = self.client.post(action_url(order, 'cancel'))

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        order.refresh_from_db()
        self.product.refresh_from_db()
        self.assertEqual(order.status, OrderStatus.CANCELLED)
        self.assertEqual(self.product.available_quantity, Decimal('100.00'))

    def test_business_completes_accepted_order(self):
        order = create_order(
            self.business,
            self.product,
            status=OrderStatus.ACCEPTED,
        )
        self.client.force_authenticate(self.business)

        response = self.client.post(action_url(order, 'complete'))

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        order.refresh_from_db()
        self.assertEqual(order.status, OrderStatus.COMPLETED)
        self.assertIsNotNone(order.decided_at)

    def test_role_restrictions_on_actions(self):
        pending = create_order(self.business, self.product)
        accepted = create_order(
            self.business, self.product, status=OrderStatus.ACCEPTED
        )

        cases = [
            (self.business, pending, 'accept'),
            (self.business, pending, 'reject'),
            (self.farmer, pending, 'cancel'),
            (self.farmer, accepted, 'complete'),
            (self.other_farmer, pending, 'accept'),
            (self.other_business, pending, 'cancel'),
        ]
        for user, order, action in cases:
            with self.subTest(user=user.username, action=action):
                self.client.force_authenticate(user)
                response = self.client.post(action_url(order, action))
                self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_invalid_status_transitions_are_rejected(self):
        accepted = create_order(
            self.business, self.product, status=OrderStatus.ACCEPTED
        )
        rejected = create_order(
            self.business, self.product, status=OrderStatus.REJECTED
        )
        cancelled = create_order(
            self.business, self.product, status=OrderStatus.CANCELLED
        )
        completed = create_order(
            self.business, self.product, status=OrderStatus.COMPLETED
        )

        cases = [
            (self.farmer, accepted, 'accept'),
            (self.farmer, rejected, 'reject'),
            (self.business, cancelled, 'cancel'),
            (self.business, pending_order(self.business, self.product), 'complete'),
            (self.business, completed, 'complete'),
        ]
        for user, order, action in cases:
            with self.subTest(action=action, status=order.status):
                self.client.force_authenticate(user)
                response = self.client.post(action_url(order, action))
                self.assertEqual(response.status_code, status.HTTP_409_CONFLICT)

    def test_cannot_accept_when_stock_no_longer_available(self):
        first = create_order(self.business, self.product, quantity='60.00')
        second = create_order(self.business, self.product, quantity='60.00')
        self.client.force_authenticate(self.farmer)

        accepted = self.client.post(action_url(first, 'accept'))
        self.assertEqual(accepted.status_code, status.HTTP_200_OK, accepted.data)

        rejected = self.client.post(action_url(second, 'accept'))
        self.assertEqual(rejected.status_code, status.HTTP_409_CONFLICT)

        self.product.refresh_from_db()
        second.refresh_from_db()
        self.assertEqual(self.product.available_quantity, Decimal('40.00'))
        self.assertEqual(second.status, OrderStatus.PENDING)

    def test_product_with_order_history_cannot_be_deleted(self):
        create_order(self.business, self.product)
        self.client.force_authenticate(self.farmer)

        response = self.client.delete(
            reverse('product-detail', args=[self.product.pk])
        )

        self.assertEqual(response.status_code, status.HTTP_409_CONFLICT)
        self.assertTrue(Product.objects.filter(pk=self.product.pk).exists())

    def test_product_with_order_history_can_be_deactivated(self):
        create_order(self.business, self.product)
        self.client.force_authenticate(self.farmer)

        response = self.client.patch(
            reverse('product-detail', args=[self.product.pk]),
            {'is_active': False},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        self.product.refresh_from_db()
        self.assertFalse(self.product.is_active)
        self.assertTrue(Product.objects.filter(pk=self.product.pk).exists())


def pending_order(buyer, product):
    return create_order(buyer, product)
