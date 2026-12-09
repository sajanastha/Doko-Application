from decimal import Decimal

from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer
from channels.testing import WebsocketCommunicator
from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.test import TransactionTestCase
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APITestCase
from rest_framework_simplejwt.tokens import AccessToken

from api.models import UserProfile
from chat.models import Conversation
from chat.services import create_message, mark_conversation_read
from config.asgi import application
from marketplace.models import Product
from orders.models import Order, OrderStatus
from .models import Notification, NotificationType
from .services import notification_group_name

User = get_user_model()

PASSWORD = 'StrongPass123!'

NOTIFICATIONS_URL = reverse('notification-list')
UNREAD_COUNT_URL = reverse('notification-unread-count')
MARK_ALL_READ_URL = reverse('notification-mark-all-read')


def create_user(username, role, **overrides):
    user = User.objects.create_user(
        username=username,
        email=f'{username}@example.com',
        password=PASSWORD,
    )
    data = {
        'role': role,
        'full_name': f'{username.title()} Person',
        'phone': '+12025550100',
        'address': '1 Example Road',
        'district': 'Central',
    }
    data.update(overrides)
    UserProfile.objects.create(user=user, **data)
    return user


def create_product(farmer, name='Maize'):
    return Product.objects.create(
        farmer=farmer.profile,
        name=name,
        category='maize',
        available_quantity=Decimal('100.00'),
        unit='kg',
        price_per_unit=Decimal('250.00'),
        location='Northern Region',
        description='Clean yellow maize.',
    )


def create_order(business, product):
    return Order.objects.create(
        buyer=business.profile,
        product=product,
        quantity=Decimal('10.00'),
        unit=product.unit,
        unit_price=product.price_per_unit,
    )


def token_for(user):
    return str(AccessToken.for_user(user))


class NotificationAPITestCase(APITestCase):

    def setUp(self):
        super().setUp()
        cache.clear()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)

    def authenticate(self, user):
        self.client.force_authenticate(user)


class NotificationAccessTests(NotificationAPITestCase):

    def test_unauthenticated_users_are_rejected(self):
        self.assertEqual(
            self.client.get(NOTIFICATIONS_URL).status_code,
            status.HTTP_401_UNAUTHORIZED,
        )
        self.assertEqual(
            self.client.get(UNREAD_COUNT_URL).status_code,
            status.HTTP_401_UNAUTHORIZED,
        )

    def test_users_only_see_their_own_notifications(self):
        mine = Notification.objects.create(
            recipient=self.farmer.profile,
            notification_type=NotificationType.ORDER_RECEIVED,
            title='Mine',
            dedup_key='mine',
        )
        Notification.objects.create(
            recipient=self.business.profile,
            notification_type=NotificationType.ORDER_ACCEPTED,
            title="Someone else's",
            dedup_key='theirs',
        )

        self.authenticate(self.farmer)
        response = self.client.get(NOTIFICATIONS_URL)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]['id'], mine.pk)
        self.assertEqual(response.data[0]['title'], 'Mine')

    def test_unread_count_and_unread_filter(self):
        Notification.objects.create(
            recipient=self.farmer.profile,
            notification_type=NotificationType.ORDER_RECEIVED,
            title='Unread',
            dedup_key='unread',
        )
        read = Notification.objects.create(
            recipient=self.farmer.profile,
            notification_type=NotificationType.ORDER_COMPLETED,
            title='Read',
            dedup_key='read',
            is_read=True,
        )
        self.assertIsNotNone(read.pk)

        self.authenticate(self.farmer)
        response = self.client.get(UNREAD_COUNT_URL)
        self.assertEqual(response.data['unread_count'], 1)

        filtered = self.client.get(NOTIFICATIONS_URL, {'unread': 'true'})
        self.assertEqual(len(filtered.data), 1)
        self.assertEqual(filtered.data[0]['title'], 'Unread')

    def test_other_users_notification_cannot_be_marked_read(self):
        notification = Notification.objects.create(
            recipient=self.business.profile,
            notification_type=NotificationType.ORDER_RECEIVED,
            title='Private',
            dedup_key='private',
        )

        self.authenticate(self.farmer)
        response = self.client.post(
            reverse('notification-mark-read', args=[notification.pk])
        )

        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)
        notification.refresh_from_db()
        self.assertFalse(notification.is_read)

    def test_mark_single_notification_read(self):
        notification = Notification.objects.create(
            recipient=self.farmer.profile,
            notification_type=NotificationType.ORDER_RECEIVED,
            title='New order',
            dedup_key='single',
        )

        self.authenticate(self.farmer)
        response = self.client.post(
            reverse('notification-mark-read', args=[notification.pk])
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data['is_read'])
        notification.refresh_from_db()
        self.assertTrue(notification.is_read)
        self.assertIsNotNone(notification.read_at)

    def test_mark_all_notifications_read(self):
        for index in range(3):
            Notification.objects.create(
                recipient=self.farmer.profile,
                notification_type=NotificationType.ORDER_RECEIVED,
                title=f'Order {index}',
                dedup_key=f'order-{index}',
            )

        self.authenticate(self.farmer)
        response = self.client.post(MARK_ALL_READ_URL)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['marked_read'], 3)
        self.assertEqual(response.data['unread_count'], 0)
        self.assertEqual(
            Notification.objects.filter(
                recipient=self.farmer.profile,
                is_read=False,
            ).count(),
            0,
        )


class OrderNotificationTests(NotificationAPITestCase):

    def setUp(self):
        super().setUp()
        self.product = create_product(self.farmer)

    def test_new_order_notifies_only_the_farmer(self):
        order = create_order(self.business, self.product)

        notification = Notification.objects.get(
            recipient=self.farmer.profile,
            dedup_key=f'order:{order.pk}:received',
        )
        self.assertEqual(
            notification.notification_type,
            NotificationType.ORDER_RECEIVED,
        )
        self.assertEqual(notification.actor, self.business.profile)
        self.assertFalse(notification.is_read)
        self.assertFalse(
            Notification.objects.filter(
                recipient=self.business.profile
            ).exists()
        )

    def test_accepting_order_notifies_buyer_once(self):
        order = create_order(self.business, self.product)
        self.authenticate(self.farmer)

        response = self.client.post(
            reverse('order-accept', args=[order.pk])
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        # A status change must never duplicate the accepted notification.
        order.refresh_from_db()
        order.save(update_fields=['status', 'updated_at'])

        accepted = Notification.objects.filter(
            recipient=self.business.profile,
            notification_type=NotificationType.ORDER_ACCEPTED,
        )
        self.assertEqual(accepted.count(), 1)
        self.assertEqual(
            accepted.first().dedup_key,
            f'order:{order.pk}:accepted',
        )

    def test_rejecting_order_notifies_buyer(self):
        order = create_order(self.business, self.product)
        self.authenticate(self.farmer)

        response = self.client.post(
            reverse('order-reject', args=[order.pk])
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        self.assertTrue(
            Notification.objects.filter(
                recipient=self.business.profile,
                notification_type=NotificationType.ORDER_REJECTED,
                order=order,
            ).exists()
        )

    def test_cancelling_order_notifies_farmer(self):
        order = create_order(self.business, self.product)
        self.authenticate(self.business)

        response = self.client.post(
            reverse('order-cancel', args=[order.pk])
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        self.assertTrue(
            Notification.objects.filter(
                recipient=self.farmer.profile,
                notification_type=NotificationType.ORDER_CANCELLED,
                order=order,
            ).exists()
        )

    def test_completing_order_notifies_farmer(self):
        order = create_order(self.business, self.product)
        order.status = OrderStatus.ACCEPTED
        order.save(update_fields=['status'])

        self.authenticate(self.business)
        response = self.client.post(
            reverse('order-complete', args=[order.pk])
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

        self.assertTrue(
            Notification.objects.filter(
                recipient=self.farmer.profile,
                notification_type=NotificationType.ORDER_COMPLETED,
                order=order,
            ).exists()
        )


class ChatNotificationTests(NotificationAPITestCase):

    def setUp(self):
        super().setUp()
        self.conversation = Conversation.objects.create(
            farmer=self.farmer.profile,
            business=self.business.profile,
        )

    def test_new_message_notifies_recipient_and_dedups(self):
        create_message(
            self.conversation,
            self.farmer.profile,
            'First message',
            broadcast=False,
        )
        create_message(
            self.conversation,
            self.farmer.profile,
            'Latest message',
            broadcast=False,
        )

        notifications = Notification.objects.filter(
            recipient=self.business.profile,
            notification_type=NotificationType.CHAT_MESSAGE,
        )
        self.assertEqual(notifications.count(), 1)
        notification = notifications.first()
        self.assertEqual(notification.body, 'Latest message')
        self.assertEqual(notification.actor, self.farmer.profile)
        self.assertFalse(notification.is_read)
        self.assertFalse(
            Notification.objects.filter(
                recipient=self.farmer.profile,
            ).exists()
        )

    def test_reply_notifies_the_other_side(self):
        create_message(
            self.conversation,
            self.business.profile,
            'Hello farmer',
            broadcast=False,
        )

        self.assertTrue(
            Notification.objects.filter(
                recipient=self.farmer.profile,
                notification_type=NotificationType.CHAT_MESSAGE,
                conversation=self.conversation,
            ).exists()
        )

    def test_reading_conversation_marks_chat_notification_read(self):
        create_message(
            self.conversation,
            self.farmer.profile,
            'Could you deliver this week?',
            broadcast=False,
        )
        notification = Notification.objects.get(
            recipient=self.business.profile,
            notification_type=NotificationType.CHAT_MESSAGE,
        )
        self.assertFalse(notification.is_read)

        mark_conversation_read(
            self.conversation,
            self.business.profile,
            broadcast=False,
        )

        notification.refresh_from_db()
        self.assertTrue(notification.is_read)
        self.assertIsNotNone(notification.read_at)


class NotificationWebSocketTests(TransactionTestCase):

    def setUp(self):
        super().setUp()
        cache.clear()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        Notification.objects.create(
            recipient=self.farmer.profile,
            notification_type=NotificationType.ORDER_RECEIVED,
            title='New order',
            dedup_key='ws-order',
        )

    def _communicator(self, token=None):
        headers = []
        if token:
            headers.append((b'authorization', f'Bearer {token}'.encode()))
        return WebsocketCommunicator(
            application,
            '/ws/notifications/',
            headers=headers,
        )

    def test_connect_receives_current_unread_count(self):
        async def scenario():
            communicator = self._communicator(token_for(self.farmer))
            connected, _ = await communicator.connect()
            self.assertTrue(connected)

            event = await communicator.receive_json_from()
            self.assertEqual(event['type'], 'notifications.update')
            self.assertEqual(event['unread_count'], 1)

            await communicator.disconnect()

        async_to_sync(scenario)()

    def test_group_updates_are_forwarded(self):
        async def scenario():
            communicator = self._communicator(token_for(self.farmer))
            connected, _ = await communicator.connect()
            self.assertTrue(connected)
            await communicator.receive_json_from()  # initial count

            channel_layer = get_channel_layer()
            await channel_layer.group_send(
                notification_group_name(self.farmer.profile.pk),
                {
                    'type': 'notifications.update',
                    'unread_count': 4,
                    'notification': None,
                },
            )

            event = await communicator.receive_json_from()
            self.assertEqual(event['type'], 'notifications.update')
            self.assertEqual(event['unread_count'], 4)

            await communicator.disconnect()

        async_to_sync(scenario)()

    def test_unauthenticated_connection_is_rejected(self):
        async def scenario():
            communicator = self._communicator()
            connected, code = await communicator.connect()
            self.assertFalse(connected)
            self.assertEqual(code, 4401)
            await communicator.disconnect()

        async_to_sync(scenario)()

    def test_query_parameter_token_is_rejected(self):
        async def scenario():
            communicator = WebsocketCommunicator(
                application,
                f'/ws/notifications/?access_token={token_for(self.farmer)}',
            )
            connected, code = await communicator.connect()
            self.assertFalse(connected)
            self.assertEqual(code, 4401)

        async_to_sync(scenario)()

    def test_flutter_subprotocol_token_connects_and_receives_updates(self):
        async def scenario():
            communicator = WebsocketCommunicator(
                application,
                '/ws/notifications/',
                subprotocols=[f'doko-auth.{token_for(self.farmer)}'],
            )
            connected, _ = await communicator.connect()
            self.assertTrue(connected)

            event = await communicator.receive_json_from()
            self.assertEqual(event['type'], 'notifications.update')
            self.assertEqual(event['unread_count'], 1)
            await communicator.disconnect()

        async_to_sync(scenario)()
