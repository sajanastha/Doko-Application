from django.core.validators import MaxLengthValidator
from django.db import models
from django.db.models import Q

from api.models import UserProfile

CHAT_MESSAGE_MAX_LENGTH = 2000


class Conversation(models.Model):
    """A one-to-one conversation between a farmer and a business.

    A conversation may be general, or it may be scoped to a marketplace
    product or an order. The database constraints below prevent duplicate
    conversations for the same pair and product context.
    """

    farmer = models.ForeignKey(
        UserProfile,
        on_delete=models.CASCADE,
        related_name='chat_conversations_as_farmer',
        limit_choices_to={'role': UserProfile.ROLE_FARMER},
    )
    business = models.ForeignKey(
        UserProfile,
        on_delete=models.CASCADE,
        related_name='chat_conversations_as_business',
        limit_choices_to={'role': UserProfile.ROLE_BUSINESS},
    )
    product = models.ForeignKey(
        'marketplace.Product',
        on_delete=models.SET_NULL,
        related_name='chat_conversations',
        null=True,
        blank=True,
    )
    order = models.ForeignKey(
        'orders.Order',
        on_delete=models.SET_NULL,
        related_name='chat_conversations',
        null=True,
        blank=True,
    )
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-updated_at', '-id']
        indexes = [
            models.Index(
                fields=['farmer', '-updated_at'],
                name='chat_conv_farmer_updated_idx',
            ),
            models.Index(
                fields=['business', '-updated_at'],
                name='chat_conv_business_updated_idx',
            ),
            models.Index(
                fields=['product', '-updated_at'],
                name='chat_conv_product_updated_idx',
            ),
        ]
        constraints = [
            models.UniqueConstraint(
                fields=['farmer', 'business', 'product'],
                condition=Q(product__isnull=False),
                name='chat_unique_conversation_product',
            ),
            models.UniqueConstraint(
                fields=['farmer', 'business'],
                condition=Q(product__isnull=True),
                name='chat_unique_conversation_general',
            ),
        ]

    def __str__(self):
        context = f' about {self.product.name}' if self.product_id else ''
        return f'Chat #{self.pk}: {self.farmer} / {self.business}{context}'

    def has_participant(self, profile):
        return bool(
            profile
            and profile.pk in (self.farmer_id, self.business_id)
        )


class Message(models.Model):
    """A message in a conversation, with recipient read tracking."""

    conversation = models.ForeignKey(
        Conversation,
        on_delete=models.CASCADE,
        related_name='messages',
    )
    sender = models.ForeignKey(
        UserProfile,
        on_delete=models.CASCADE,
        related_name='chat_messages',
    )
    content = models.TextField(
        validators=[MaxLengthValidator(CHAT_MESSAGE_MAX_LENGTH)],
    )
    created_at = models.DateTimeField(auto_now_add=True)
    read_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ['-created_at', '-id']
        indexes = [
            models.Index(
                fields=['conversation', '-created_at'],
                name='chat_msg_conv_created_idx',
            ),
            models.Index(
                fields=['conversation', 'read_at'],
                name='chat_msg_conv_read_idx',
            ),
        ]

    def __str__(self):
        return f'Message #{self.pk} in conversation #{self.conversation_id}'

    @property
    def is_read(self):
        return self.read_at is not None
