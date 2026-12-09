from django.db import models
from django.utils import timezone

from api.models import UserProfile


class NotificationType(models.TextChoices):
    """DOKO events that can appear in a user's notification feed."""

    CHAT_MESSAGE = 'chat_message', 'New chat message'
    ORDER_RECEIVED = 'order_received', 'New order received'
    ORDER_ACCEPTED = 'order_accepted', 'Order accepted'
    ORDER_REJECTED = 'order_rejected', 'Order rejected'
    ORDER_COMPLETED = 'order_completed', 'Order completed'
    ORDER_CANCELLED = 'order_cancelled', 'Order cancelled'
    ORDER_STATUS = 'order_status', 'Order status update'


class Notification(models.Model):
    """One event shown to a single recipient.

    `dedup_key` is unique per recipient so repeated events (for example the
    same order status change) never create duplicate rows. Chat notifications
    reuse a single row per conversation and are re-opened on new messages.
    """

    recipient = models.ForeignKey(
        UserProfile,
        on_delete=models.CASCADE,
        related_name='notifications',
    )
    actor = models.ForeignKey(
        UserProfile,
        on_delete=models.SET_NULL,
        null=True,
        blank=True,
        related_name='sent_notifications',
    )
    notification_type = models.CharField(
        max_length=32,
        choices=NotificationType.choices,
    )
    title = models.CharField(max_length=200)
    body = models.TextField(blank=True)

    order = models.ForeignKey(
        'orders.Order',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='notifications',
    )
    conversation = models.ForeignKey(
        'chat.Conversation',
        on_delete=models.CASCADE,
        null=True,
        blank=True,
        related_name='notifications',
    )

    dedup_key = models.CharField(max_length=120)
    is_read = models.BooleanField(default=False)
    read_at = models.DateTimeField(null=True, blank=True)
    # Event time, updated when a chat notification is refreshed for a new
    # message. Defaulting to timezone.now keeps it editable on update.
    created_at = models.DateTimeField(default=timezone.now)

    class Meta:
        ordering = ['-created_at', '-id']
        constraints = [
            models.UniqueConstraint(
                fields=['recipient', 'dedup_key'],
                name='notification_recipient_dedup',
            ),
        ]
        indexes = [
            models.Index(
                fields=['recipient', 'is_read', '-created_at'],
                name='notification_unread_idx',
            ),
        ]

    def __str__(self):
        return f'{self.notification_type} for {self.recipient_id}'
