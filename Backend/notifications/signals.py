import logging

from django.db.models.signals import post_save, pre_save
from django.dispatch import receiver

from chat.models import Message
from orders.models import Order
from . import services

logger = logging.getLogger(__name__)


@receiver(pre_save, sender=Order)
def capture_previous_order_status(sender, instance, **kwargs):
    """Remember the stored status so post_save can detect a transition."""

    if instance.pk:
        instance._previous_status = (
            Order.objects.filter(pk=instance.pk)
            .values_list('status', flat=True)
            .first()
        )
    else:
        instance._previous_status = None


@receiver(post_save, sender=Order)
def handle_order_saved(sender, instance, created, **kwargs):
    try:
        if created:
            services.notify_order_received(instance)
            return

        previous = getattr(instance, '_previous_status', None)
        if previous and previous != instance.status:
            services.notify_order_status(instance, previous)
            # The ordering row can be reused by future status changes.
            instance._previous_status = instance.status
    except Exception:  # pragma: no cover - notifications must never break orders
        logger.exception('Could not create an order notification')


@receiver(post_save, sender=Message)
def handle_message_saved(sender, instance, created, **kwargs):
    if not created:
        return
    try:
        services.notify_chat_message(instance)
    except Exception:  # pragma: no cover - notifications must never break chat
        logger.exception('Could not create a chat notification')
