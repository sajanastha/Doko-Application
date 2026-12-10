import logging

from asgiref.sync import async_to_sync
from channels.layers import get_channel_layer
from django.utils import timezone

from users.public import profile_display_name
from .models import Notification, NotificationType

logger = logging.getLogger(__name__)

CHAT_PREVIEW_LENGTH = 140


def notification_group_name(profile_id):
    return f'notifications_user_{profile_id}'


def unread_count(profile):
    if profile is None:
        return 0
    return Notification.objects.filter(
        recipient=profile,
        is_read=False,
    ).count()


def _broadcast(profile, notification=None):
    """Push a live update to every open notification socket of a user."""

    channel_layer = get_channel_layer()
    if channel_layer is None or profile is None:
        return

    try:
        from .serializers import NotificationSerializer

        payload = {
            'type': 'notifications.update',
            'unread_count': unread_count(profile),
            'notification': (
                NotificationSerializer(notification).data
                if notification is not None
                else None
            ),
        }
        async_to_sync(channel_layer.group_send)(
            notification_group_name(profile.pk),
            payload,
        )
    except Exception:  # pragma: no cover - never break the caller
        logger.exception('Could not broadcast notification update')


def broadcast_unread(profile):
    _broadcast(profile, None)


def mark_chat_notifications_read(conversation, recipient, broadcast=True):
    now = timezone.now()
    updated = Notification.objects.filter(
        recipient=recipient,
        conversation=conversation,
        notification_type=NotificationType.CHAT_MESSAGE,
        is_read=False,
    ).update(is_read=True, read_at=now)
    if updated and broadcast:
        broadcast_unread(recipient)


def notify(
    *,
    recipient,
    notification_type,
    title,
    body='',
    actor=None,
    order=None,
    conversation=None,
    dedup_key,
    reuse=False,
):
    """Create (or refresh) one notification without duplicating events."""

    if recipient is None:
        return None

    defaults = {
        'actor': actor,
        'notification_type': notification_type,
        'title': title,
        'body': body,
        'order': order,
        'conversation': conversation,
        'is_read': False,
        'read_at': None,
        'created_at': timezone.now(),
    }

    notification, created = Notification.objects.get_or_create(
        recipient=recipient,
        dedup_key=dedup_key,
        defaults=defaults,
    )

    if created:
        _broadcast(recipient, notification)
        return notification

    if reuse:
        # Re-surface the same row (chat) and move it to the top of the feed.
        for field, value in defaults.items():
            setattr(notification, field, value)
        notification.save(update_fields=list(defaults.keys()))
        _broadcast(recipient, notification)

    return notification


def _name(profile):
    return profile_display_name(profile) or 'DOKO user'


def notify_order_received(order):
    farmer = order.product.farmer
    buyer = order.buyer
    return notify(
        recipient=farmer,
        actor=buyer,
        order=order,
        notification_type=NotificationType.ORDER_RECEIVED,
        title='New order received',
        body=(
            f'{_name(buyer)} ordered {order.quantity} {order.unit} '
            f'of {order.product.name}.'
        ),
        dedup_key=f'order:{order.pk}:received',
    )


def notify_order_status(order, previous_status):
    from orders.models import OrderStatus

    status = order.status
    farmer = order.product.farmer
    buyer = order.buyer
    product_name = order.product.name

    if status == OrderStatus.ACCEPTED:
        recipient, actor = buyer, farmer
        notification_type = NotificationType.ORDER_ACCEPTED
        title = 'Order accepted'
        body = f'{_name(farmer)} accepted your order for {product_name}.'
    elif status == OrderStatus.REJECTED:
        recipient, actor = buyer, farmer
        notification_type = NotificationType.ORDER_REJECTED
        title = 'Order rejected'
        body = f'{_name(farmer)} rejected your order for {product_name}.'
    elif status == OrderStatus.COMPLETED:
        recipient, actor = farmer, buyer
        notification_type = NotificationType.ORDER_COMPLETED
        title = 'Order completed'
        body = f'{_name(buyer)} marked the order for {product_name} as received.'
    elif status == OrderStatus.CANCELLED:
        recipient, actor = farmer, buyer
        notification_type = NotificationType.ORDER_CANCELLED
        title = 'Order cancelled'
        body = f'{_name(buyer)} cancelled the order for {product_name}.'
    else:
        recipient, actor = buyer, farmer
        notification_type = NotificationType.ORDER_STATUS
        title = 'Order status updated'
        body = f'The order for {product_name} is now {status}.'

    return notify(
        recipient=recipient,
        actor=actor,
        order=order,
        notification_type=notification_type,
        title=title,
        body=body,
        dedup_key=f'order:{order.pk}:{status}',
    )


def notify_chat_message(message):
    conversation = message.conversation
    sender = message.sender

    if sender.pk == conversation.farmer_id:
        recipient = conversation.business
    elif sender.pk == conversation.business_id:
        recipient = conversation.farmer
    else:
        return None

    content = (message.content or '').strip()
    if len(content) > CHAT_PREVIEW_LENGTH:
        content = content[: CHAT_PREVIEW_LENGTH - 3].rstrip() + '...'

    return notify(
        recipient=recipient,
        actor=sender,
        conversation=conversation,
        notification_type=NotificationType.CHAT_MESSAGE,
        title=f'New message from {_name(sender)}',
        body=content,
        dedup_key=f'chat:{conversation.pk}',
        reuse=True,
    )
