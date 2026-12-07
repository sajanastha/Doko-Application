import json

from channels.db import database_sync_to_async
from channels.generic.websocket import AsyncWebsocketConsumer

from api.models import UserProfile
from .models import Conversation
from .services import (
    consume_websocket_rate_limit,
    conversation_group_name,
    create_message,
    mark_conversation_read,
    serialize_message,
)
from .validation import normalize_message_content


@database_sync_to_async
def load_conversation(conversation_id):
    return Conversation.objects.select_related(
        'farmer__user',
        'business__user',
        'product',
    ).filter(pk=conversation_id).first()


class ChatConsumer(AsyncWebsocketConsumer):
    """Authenticated real-time message stream for one conversation."""

    async def connect(self):
        user = self.scope.get('user')
        profile = self.scope.get('profile')

        if not getattr(user, 'is_authenticated', False) or not profile:
            await self.close(code=4401)
            return

        if profile.role not in (
            UserProfile.ROLE_FARMER,
            UserProfile.ROLE_BUSINESS,
        ):
            await self.close(code=4401)
            return

        self.profile = profile
        conversation_id = self.scope['url_route']['kwargs']['conversation_id']
        self.conversation = await load_conversation(conversation_id)

        if self.conversation is None:
            await self.close(code=4404)
            return

        if not self.conversation.has_participant(profile):
            await self.close(code=4403)
            return

        self.group_name = conversation_group_name(self.conversation.pk)
        await self.channel_layer.group_add(self.group_name, self.channel_name)
        await self.accept()

    async def disconnect(self, close_code):
        group_name = getattr(self, 'group_name', None)
        if group_name:
            await self.channel_layer.group_discard(
                group_name,
                self.channel_name,
            )

    async def receive(self, text_data=None, bytes_data=None):
        if text_data is None:
            await self._send_error('invalid_payload', 'Text messages are required.')
            return

        try:
            payload = json.loads(text_data)
        except (TypeError, ValueError):
            await self._send_error('invalid_payload', 'Invalid JSON payload.')
            return

        if not isinstance(payload, dict):
            await self._send_error('invalid_payload', 'Invalid message payload.')
            return

        action = payload.get('type', 'chat.message')
        if action in {'chat.message', 'message', 'send_message'}:
            await self._receive_message(payload)
            return

        if action in {'chat.read', 'read', 'mark_read'}:
            await self._receive_read()
            return

        await self._send_error('unsupported_action', 'Unsupported message type.')

    async def _receive_message(self, payload):
        allowed = await database_sync_to_async(
            consume_websocket_rate_limit
        )(self.profile.pk)
        if not allowed:
            await self._send_error(
                'rate_limited',
                'Too many messages. Please slow down.',
            )
            return

        raw_content = payload.get('content', payload.get('message'))
        try:
            content = normalize_message_content(raw_content)
        except ValueError as exc:
            await self._send_error('invalid_message', str(exc))
            return

        try:
            message = await database_sync_to_async(create_message)(
                self.conversation,
                self.profile,
                content,
                broadcast=False,
            )
        except ValueError as exc:
            await self._send_error('invalid_message', str(exc))
            return

        payload = await database_sync_to_async(serialize_message)(message)
        await self.channel_layer.group_send(
            self.group_name,
            {
                'type': 'chat.message',
                'message': payload,
            },
        )

    async def _receive_read(self):
        allowed = await database_sync_to_async(
            consume_websocket_rate_limit
        )(self.profile.pk)
        if not allowed:
            await self._send_error(
                'rate_limited',
                'Too many requests. Please slow down.',
            )
            return

        message_ids, read_at = await database_sync_to_async(
            mark_conversation_read
        )(self.conversation, self.profile, broadcast=False)

        if message_ids:
            await self.channel_layer.group_send(
                self.group_name,
                {
                    'type': 'chat.messages_read',
                    'conversation_id': self.conversation.pk,
                    'reader_id': self.profile.pk,
                    'message_ids': message_ids,
                    'read_at': read_at.isoformat(),
                },
            )
            return

        await self._send_json(
            {
                'type': 'chat.messages_read',
                'conversation_id': self.conversation.pk,
                'reader_id': self.profile.pk,
                'message_ids': [],
                'read_at': read_at.isoformat(),
            }
        )

    async def chat_message(self, event):
        await self._send_json(
            {
                'type': 'chat.message',
                'message': event['message'],
            }
        )

    async def chat_messages_read(self, event):
        await self._send_json(
            {
                'type': 'chat.messages_read',
                'conversation_id': event['conversation_id'],
                'reader_id': event['reader_id'],
                'message_ids': event['message_ids'],
                'read_at': event['read_at'],
            }
        )

    async def _send_error(self, code, message):
        await self._send_json(
            {
                'type': 'chat.error',
                'code': code,
                'detail': message,
            }
        )

    async def _send_json(self, payload):
        await self.send(text_data=json.dumps(payload))
