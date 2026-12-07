from decimal import Decimal

from django.core.validators import MinValueValidator
from django.db import models
from django.db.models import Q

from api.models import UserProfile
from marketplace.models import Product, QuantityUnit


class OrderStatus(models.TextChoices):
    PENDING = 'pending', 'Pending'
    ACCEPTED = 'accepted', 'Accepted'
    REJECTED = 'rejected', 'Rejected'
    CANCELLED = 'cancelled', 'Cancelled'
    COMPLETED = 'completed', 'Completed'


class Order(models.Model):
    """A business order for a farmer's listed product.

    Price and unit are snapshotted at creation time so later product edits do
    not change historical orders. Stock is reduced only when the farmer
    accepts the order, inside a locked transaction.
    """

    product = models.ForeignKey(
        Product,
        on_delete=models.PROTECT,
        related_name='orders',
    )
    buyer = models.ForeignKey(
        UserProfile,
        on_delete=models.PROTECT,
        limit_choices_to={'role': UserProfile.ROLE_BUSINESS},
        related_name='orders_placed',
    )

    quantity = models.DecimalField(
        max_digits=14,
        decimal_places=2,
        validators=[MinValueValidator(Decimal('0.01'))],
    )
    unit = models.CharField(max_length=10, choices=QuantityUnit.choices)
    unit_price = models.DecimalField(max_digits=12, decimal_places=2)
    total_price = models.DecimalField(
        max_digits=20,
        decimal_places=2,
        editable=False,
    )

    status = models.CharField(
        max_length=20,
        choices=OrderStatus.choices,
        default=OrderStatus.PENDING,
    )
    note = models.TextField(blank=True)

    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)
    decided_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(
                fields=['buyer', '-created_at'],
                name='orders_buyer_created_idx',
            ),
            models.Index(
                fields=['product', 'status', '-created_at'],
                name='orders_product_status_idx',
            ),
            models.Index(
                fields=['status', '-created_at'],
                name='orders_status_created_idx',
            ),
        ]
        constraints = [
            models.CheckConstraint(
                condition=Q(quantity__gt=0),
                name='orders_quantity_positive',
            ),
        ]

    def __str__(self):
        return f'Order #{self.pk} - {self.product.name} - {self.status}'

    def save(self, *args, **kwargs):
        if self.quantity is not None and self.unit_price is not None:
            quantity = Decimal(str(self.quantity))
            unit_price = Decimal(str(self.unit_price))
            self.total_price = (quantity * unit_price).quantize(Decimal('0.01'))
        super().save(*args, **kwargs)
