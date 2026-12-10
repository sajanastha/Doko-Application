import time

from asgiref.sync import async_to_sync
from django.conf import settings
from django.core.cache import cache
from django.utils import timezone
from channels.layers import get_channel_layer

from .models import Conversation, Message
from .validation import normalize_message_content


def conversation_group_name(conversation_id):
    return f'chat_conversation_{conversation_id}'


def _broadcast(group_name, event):
    channel_layer = get_channel_layer()
    if channel_layer is None:
        return
    async_to_sync(channel_layer.group_send)(group_name, event)


def serialize_message(message):
    # Imported lazily to keep model/service imports simple.
    from .serializers import ChatMessageSerializer

    return ChatMessageSerializer(message).data


def broadcast_message(message):
    _broadcast(
        conversation_group_name(message.conversation_id),
        {
            'type': 'chat.message',
            'message': serialize_message(message),
        },
    )


def broadcast_messages_read(conversation_id, reader_id, message_ids, read_at):
    _broadcast(
        conversation_group_name(conversation_id),
        {
            'type': 'chat.messages_read',
            'conversation_id': conversation_id,
            'reader_id': reader_id,
            'message_ids': message_ids,
            'read_at': read_at.isoformat(),
        },
    )


def create_message(conversation, sender, content, broadcast=True):
    """Validate, persist, and optionally broadcast a new message."""

    content = normalize_message_content(content)

    if not conversation.has_participant(sender):
        raise ValueError('You are not a participant in this conversation.')

    message = Message.objects.create(
        conversation=conversation,
        sender=sender,
        content=content,
    )

    now = timezone.now()
    Conversation.objects.filter(pk=conversation.pk).update(updated_at=now)
    conversation.updated_at = now

    if broadcast:
        broadcast_message(message)

    return message


def mark_conversation_read(conversation, reader, broadcast=True):
    """Mark unread messages sent by the other participant as read."""

    if not conversation.has_participant(reader):
        raise ValueError('You are not a participant in this conversation.')

    now = timezone.now()
    queryset = Message.objects.filter(
        conversation=conversation,
        read_at__isnull=True,
    ).exclude(sender=reader)

    message_ids = list(queryset.values_list('pk', flat=True))
    if message_ids:
        queryset.update(read_at=now)
        if broadcast:
            broadcast_messages_read(
                conversation.pk,
                reader.pk,
                message_ids,
                now,
            )

    from notifications.services import mark_chat_notifications_read

    mark_chat_notifications_read(
        conversation,
        reader,
        broadcast=broadcast,
    )

    return message_ids, now


def consume_websocket_rate_limit(profile_id):
    """Fixed-window WebSocket message limiter backed by Django's cache."""

    limit = int(getattr(settings, 'CHAT_WS_MESSAGE_LIMIT', 60))
    window = int(getattr(settings, 'CHAT_WS_MESSAGE_WINDOW', 60))

    if limit <= 0:
        return False

    now = int(time.time())
    key = f'chat_ws_rate:{profile_id}:{now // max(window, 1)}'

    if cache.add(key, 1, timeout=max(window, 1)):
        return True

    try:
        count = cache.incr(key)
    except ValueError:
        cache.set(key, 1, timeout=max(window, 1))
        return True

    return count <= limit
