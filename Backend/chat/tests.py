from datetime import timedelta
from decimal import Decimal
from unittest.mock import patch

from asgiref.sync import async_to_sync
from channels.testing import WebsocketCommunicator
from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.test import TransactionTestCase, override_settings
from django.urls import reverse
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APITestCase
from rest_framework_simplejwt.tokens import AccessToken

from api.models import UserProfile
from config.asgi import application
from config.throttling import ChatMessageRateThrottle
from marketplace.models import Product
from orders.models import Order
from .models import Conversation, Message
from .services import create_message

User = get_user_model()

PASSWORD = 'StrongPass123!'

CONVERSATIONS_URL = reverse('chat-conversation-list-create')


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


def create_conversation(farmer, business, **overrides):
    return Conversation.objects.create(
        farmer=farmer.profile,
        business=business.profile,
        **overrides,
    )


def conversation_detail_url(conversation):
    return reverse('chat-conversation-detail', args=[conversation.pk])


def conversation_messages_url(conversation):
    return reverse('chat-message-list-create', args=[conversation.pk])


def conversation_read_url(conversation):
    return reverse('chat-conversation-read', args=[conversation.pk])


def websocket_path(conversation):
    return f'/ws/chat/conversations/{conversation.pk}/'


def token_for(user):
    return str(AccessToken.for_user(user))


class ChatAPITestCase(APITestCase):

    def setUp(self):
        super().setUp()
        cache.clear()

    def authenticate(self, user):
        self.client.force_authenticate(user)


class ConversationCreationTests(ChatAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.product = create_product(self.farmer)

    def test_farmer_can_start_conversation_with_business(self):
        self.authenticate(self.farmer)

        response = self.client.post(
            CONVERSATIONS_URL,
            {
                'participant': self.business.profile.pk,
                'message': 'Hello, is the maize available?',
            },
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        conversation = Conversation.objects.get()
        self.assertEqual(conversation.farmer, self.farmer.profile)
        self.assertEqual(conversation.business, self.business.profile)
        self.assertEqual(conversation.messages.count(), 1)
        self.assertEqual(
            response.data['last_message']['content'],
            'Hello, is the maize available?',
        )
        self.assertEqual(response.data['unread_count'], 0)

    def test_business_can_start_conversation_with_farmer(self):
        self.authenticate(self.business)

        response = self.client.post(
            CONVERSATIONS_URL,
            {
                'participant': self.farmer.profile.pk,
                'product': self.product.pk,
                'message': 'Can you supply 50 bags?',
            },
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        conversation = Conversation.objects.get()
        self.assertEqual(conversation.farmer, self.farmer.profile)
        self.assertEqual(conversation.business, self.business.profile)
        self.assertEqual(conversation.product, self.product)

    def test_duplicate_general_conversation_returns_existing(self):
        self.authenticate(self.farmer)
        payload = {'participant': self.business.profile.pk}

        first = self.client.post(CONVERSATIONS_URL, payload, format='json')
        second = self.client.post(CONVERSATIONS_URL, payload, format='json')

        self.assertEqual(first.status_code, status.HTTP_201_CREATED)
        self.assertEqual(second.status_code, status.HTTP_200_OK)
        self.assertEqual(first.data['id'], second.data['id'])
        self.assertEqual(Conversation.objects.count(), 1)

    def test_duplicate_product_conversation_returns_existing(self):
        self.authenticate(self.farmer)
        payload = {
            'participant': self.business.profile.pk,
            'product': self.product.pk,
        }

        first = self.client.post(CONVERSATIONS_URL, payload, format='json')
        second = self.client.post(CONVERSATIONS_URL, payload, format='json')

        self.assertEqual(first.status_code, status.HTTP_201_CREATED)
        self.assertEqual(second.status_code, status.HTTP_200_OK)
        self.assertEqual(Conversation.objects.count(), 1)

        general = self.client.post(
            CONVERSATIONS_URL,
            {'participant': self.business.profile.pk},
            format='json',
        )
        self.assertEqual(general.status_code, status.HTTP_201_CREATED)
        self.assertEqual(Conversation.objects.count(), 2)

    def test_conversation_can_reference_an_order(self):
        order = create_order(self.business, self.product)
        self.authenticate(self.business)

        response = self.client.post(
            CONVERSATIONS_URL,
            {
                'participant': self.farmer.profile.pk,
                'order': order.pk,
            },
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        conversation = Conversation.objects.get()
        self.assertEqual(conversation.order, order)
        self.assertEqual(conversation.product, self.product)

    def test_conversation_requires_one_farmer_and_one_business(self):
        self.authenticate(self.farmer)

        response = self.client.post(
            CONVERSATIONS_URL,
            {'participant': self.other_farmer.profile.pk},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('participant', response.data)

    def test_product_must_belong_to_the_farmer(self):
        other_product = create_product(self.other_farmer, name='Rice')
        self.authenticate(self.farmer)

        response = self.client.post(
            CONVERSATIONS_URL,
            {
                'participant': self.business.profile.pk,
                'product': other_product.pk,
            },
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('product', response.data)


class ConversationAccessTests(ChatAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.other_business = create_user('business2', UserProfile.ROLE_BUSINESS)
        self.conversation = create_conversation(self.farmer, self.business)
        self.other_conversation = create_conversation(
            self.other_farmer,
            self.other_business,
        )

    def test_users_only_list_their_own_conversations(self):
        self.authenticate(self.farmer)
        response = self.client.get(CONVERSATIONS_URL)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]['id'], self.conversation.pk)

        self.authenticate(self.other_business)
        response = self.client.get(CONVERSATIONS_URL)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]['id'], self.other_conversation.pk)

    def test_non_participant_cannot_read_conversation_detail(self):
        self.authenticate(self.other_farmer)

        response = self.client.get(conversation_detail_url(self.conversation))

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_non_participant_cannot_read_or_send_messages(self):
        self.authenticate(self.other_farmer)
        url = conversation_messages_url(self.conversation)

        read_response = self.client.get(url)
        send_response = self.client.post(
            url,
            {'content': 'I should not be here.'},
            format='json',
        )

        self.assertEqual(read_response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertEqual(send_response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertFalse(Message.objects.exists())

    def test_non_participant_cannot_mark_conversation_read(self):
        self.authenticate(self.other_business)

        response = self.client.post(conversation_read_url(self.conversation))

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_unauthenticated_users_are_rejected(self):
        response = self.client.get(conversation_detail_url(self.conversation))

        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class MessageAPITests(ChatAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.conversation = create_conversation(self.farmer, self.business)

    def test_participant_can_send_message(self):
        self.authenticate(self.farmer)

        response = self.client.post(
            conversation_messages_url(self.conversation),
            {'content': '  Fresh maize is ready.  '},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        message = Message.objects.get()
        self.assertEqual(message.conversation, self.conversation)
        self.assertEqual(message.sender, self.farmer.profile)
        self.assertEqual(message.content, 'Fresh maize is ready.')
        self.assertIsNone(message.read_at)
        self.assertEqual(response.data['content'], 'Fresh maize is ready.')
        self.assertEqual(response.data['sender_id'], self.farmer.profile.pk)
        self.assertFalse(response.data['is_read'])
        self.assertIn('sent_at', response.data)

    def test_empty_and_invalid_messages_are_rejected(self):
        self.authenticate(self.farmer)
        url = conversation_messages_url(self.conversation)

        for content in ['', '   ', 'x' * 2001]:
            with self.subTest(content_length=len(content)):
                response = self.client.post(
                    url,
                    {'content': content},
                    format='json',
                )
                self.assertEqual(
                    response.status_code,
                    status.HTTP_400_BAD_REQUEST,
                )

        self.assertFalse(Message.objects.exists())

    def test_message_history_is_paginated(self):
        for index in range(5):
            create_message(
                self.conversation,
                self.farmer.profile,
                f'Message {index}',
                broadcast=False,
            )

        self.authenticate(self.business)
        response = self.client.get(
            conversation_messages_url(self.conversation),
            {'page_size': 2},
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['count'], 5)
        self.assertEqual(len(response.data['results']), 2)
        self.assertIsNotNone(response.data['next'])
        self.assertEqual(
            response.data['results'][0]['content'],
            'Message 4',
        )

    def test_read_and_unread_status(self):
        first = create_message(
            self.conversation,
            self.farmer.profile,
            'First',
            broadcast=False,
        )
        second = create_message(
            self.conversation,
            self.farmer.profile,
            'Second',
            broadcast=False,
        )
        reply = create_message(
            self.conversation,
            self.business.profile,
            'Reply',
            broadcast=False,
        )

        self.authenticate(self.business)
        detail = self.client.get(conversation_detail_url(self.conversation))
        self.assertEqual(detail.data['unread_count'], 2)

        self.authenticate(self.farmer)
        detail = self.client.get(conversation_detail_url(self.conversation))
        self.assertEqual(detail.data['unread_count'], 1)

        self.authenticate(self.business)
        response = self.client.post(conversation_read_url(self.conversation))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['marked_read'], 2)

        first.refresh_from_db()
        second.refresh_from_db()
        reply.refresh_from_db()
        self.assertIsNotNone(first.read_at)
        self.assertIsNotNone(second.read_at)
        self.assertIsNone(reply.read_at)

        detail = self.client.get(conversation_detail_url(self.conversation))
        self.assertEqual(detail.data['unread_count'], 0)

        self.authenticate(self.farmer)
        detail = self.client.get(conversation_detail_url(self.conversation))
        self.assertEqual(detail.data['unread_count'], 1)


class ChatRateLimitTests(ChatAPITestCase):

    def setUp(self):
        super().setUp()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.conversation = create_conversation(self.farmer, self.business)

    def test_message_sending_is_rate_limited(self):
        with patch.object(
            ChatMessageRateThrottle,
            'THROTTLE_RATES',
            {'chat_message': '2/min'},
        ):
            self.authenticate(self.farmer)
            url = conversation_messages_url(self.conversation)

            for index in range(2):
                response = self.client.post(
                    url,
                    {'content': f'Message {index}'},
                    format='json',
                )
                self.assertEqual(response.status_code, status.HTTP_201_CREATED)

            throttled = self.client.post(
                url,
                {'content': 'Too many'},
                format='json',
            )

            self.assertEqual(
                throttled.status_code,
                status.HTTP_429_TOO_MANY_REQUESTS,
            )
            self.assertIn('detail', throttled.data)
            self.assertEqual(Message.objects.count(), 2)


class ChatWebSocketTests(TransactionTestCase):

    def setUp(self):
        super().setUp()
        cache.clear()
        self.farmer = create_user('farmer1', UserProfile.ROLE_FARMER)
        self.business = create_user('business1', UserProfile.ROLE_BUSINESS)
        self.other_farmer = create_user('farmer2', UserProfile.ROLE_FARMER)
        self.conversation = create_conversation(self.farmer, self.business)

    async def _connect(self, user, conversation, token=None):
        if token is None:
            token = token_for(user)

        headers = []
        if token:
            headers.append(
                (b'authorization', f'Bearer {token}'.encode())
            )

        communicator = WebsocketCommunicator(
            application,
            websocket_path(conversation),
            headers=headers,
        )
        connected, _ = await communicator.connect()
        return communicator, connected

    def test_farmer_and_business_can_exchange_realtime_messages(self):
        async def scenario():
            farmer_socket, farmer_connected = await self._connect(
                self.farmer,
                self.conversation,
            )
            business_socket, business_connected = await self._connect(
                self.business,
                self.conversation,
            )
            self.assertTrue(farmer_connected)
            self.assertTrue(business_connected)

            try:
                await farmer_socket.send_json_to(
                    {'content': 'The maize is ready.'}
                )
                farmer_event = await farmer_socket.receive_json_from()
                business_event = await business_socket.receive_json_from()

                self.assertEqual(farmer_event['type'], 'chat.message')
                self.assertEqual(business_event['type'], 'chat.message')
                self.assertEqual(
                    business_event['message']['content'],
                    'The maize is ready.',
                )
                self.assertEqual(
                    business_event['message']['sender_id'],
                    self.farmer.profile.pk,
                )

                await business_socket.send_json_to(
                    {'content': 'Great, please reserve 20 bags.'}
                )
                event = await farmer_socket.receive_json_from()
                self.assertEqual(event['type'], 'chat.message')
                self.assertEqual(
                    event['message']['content'],
                    'Great, please reserve 20 bags.',
                )
            finally:
                await farmer_socket.disconnect()
                await business_socket.disconnect()

        async_to_sync(scenario)()

        messages = list(Message.objects.order_by('created_at'))
        self.assertEqual(len(messages), 2)
        self.assertEqual(messages[0].sender, self.farmer.profile)
        self.assertEqual(messages[1].sender, self.business.profile)

    def test_websocket_rejects_query_parameter_token(self):
        async def scenario():
            communicator = WebsocketCommunicator(
                application,
                f'{websocket_path(self.conversation)}?token='
                f'{token_for(self.farmer)}',
            )
            connected, code = await communicator.connect()
            self.assertFalse(connected)
            self.assertEqual(code, 4401)

        async_to_sync(scenario)()

    def test_websocket_accepts_flutter_subprotocol_token(self):
        async def scenario():
            communicator = WebsocketCommunicator(
                application,
                websocket_path(self.conversation),
                subprotocols=[f'doko-auth.{token_for(self.farmer)}'],
            )
            connected, _ = await communicator.connect()
            self.assertTrue(connected)
            await communicator.disconnect()

        async_to_sync(scenario)()

    def test_unauthorized_websocket_connections_are_rejected(self):
        async def scenario():
            no_token = WebsocketCommunicator(
                application,
                websocket_path(self.conversation),
            )
            connected, code = await no_token.connect()
            self.assertFalse(connected)
            self.assertEqual(code, 4401)

            invalid_token = WebsocketCommunicator(
                application,
                websocket_path(self.conversation),
                headers=[(b'authorization', b'Bearer invalid-token')],
            )
            connected, code = await invalid_token.connect()
            self.assertFalse(connected)
            self.assertEqual(code, 4401)

            expired_token = AccessToken.for_user(self.farmer)
            expired_token.set_exp(
                from_time=timezone.now() - timedelta(days=2),
            )
            expired = WebsocketCommunicator(
                application,
                websocket_path(self.conversation),
                headers=[
                    (
                        b'authorization',
                        f'Bearer {expired_token}'.encode(),
                    )
                ],
            )
            connected, code = await expired.connect()
            self.assertFalse(connected)
            self.assertEqual(code, 4401)

            outsider, connected = await self._connect(
                self.other_farmer,
                self.conversation,
            )
            self.assertFalse(connected)
            await outsider.disconnect()

        async_to_sync(scenario)()

    def test_missing_conversation_is_rejected(self):
        async def scenario():
            communicator = WebsocketCommunicator(
                application,
                '/ws/chat/conversations/999999/',
                headers=[
                    (
                        b'authorization',
                        f'Bearer {token_for(self.farmer)}'.encode(),
                    )
                ],
            )
            connected, code = await communicator.connect()
            self.assertFalse(connected)
            self.assertEqual(code, 4404)

        async_to_sync(scenario)()

    def test_websocket_rejects_empty_messages(self):
        async def scenario():
            communicator, connected = await self._connect(
                self.farmer,
                self.conversation,
            )
            self.assertTrue(connected)

            try:
                await communicator.send_json_to({'content': '   '})
                event = await communicator.receive_json_from()
                self.assertEqual(event['type'], 'chat.error')
                self.assertEqual(event['code'], 'invalid_message')
            finally:
                await communicator.disconnect()

        async_to_sync(scenario)()

        self.assertFalse(Message.objects.exists())

    def test_websocket_marks_messages_as_read(self):
        first = create_message(
            self.conversation,
            self.farmer.profile,
            'First',
            broadcast=False,
        )
        second = create_message(
            self.conversation,
            self.farmer.profile,
            'Second',
            broadcast=False,
        )

        async def scenario():
            communicator, connected = await self._connect(
                self.business,
                self.conversation,
            )
            self.assertTrue(connected)

            try:
                await communicator.send_json_to({'type': 'chat.read'})
                event = await communicator.receive_json_from()
                self.assertEqual(event['type'], 'chat.messages_read')
                self.assertEqual(
                    sorted(event['message_ids']),
                    sorted([first.pk, second.pk]),
                )
            finally:
                await communicator.disconnect()

        async_to_sync(scenario)()

        first.refresh_from_db()
        second.refresh_from_db()
        self.assertIsNotNone(first.read_at)
        self.assertIsNotNone(second.read_at)

    @override_settings(
        CHAT_WS_MESSAGE_LIMIT=2,
        CHAT_WS_MESSAGE_WINDOW=60,
    )
    def test_websocket_message_rate_limit(self):
        async def scenario():
            communicator, connected = await self._connect(
                self.farmer,
                self.conversation,
            )
            self.assertTrue(connected)

            try:
                for index in range(2):
                    await communicator.send_json_to(
                        {'content': f'Message {index}'}
                    )
                    event = await communicator.receive_json_from()
                    self.assertEqual(event['type'], 'chat.message')

                await communicator.send_json_to({'content': 'Too many'})
                event = await communicator.receive_json_from()
                self.assertEqual(event['type'], 'chat.error')
                self.assertEqual(event['code'], 'rate_limited')
            finally:
                await communicator.disconnect()

        async_to_sync(scenario)()

        self.assertEqual(Message.objects.count(), 2)
