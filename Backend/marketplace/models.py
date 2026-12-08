from decimal import Decimal

from django.core.exceptions import ValidationError
from django.core.validators import FileExtensionValidator, MinValueValidator
from django.db import models
from django.db.models import Q

from api.models import UserProfile


class ProductCategory(models.TextChoices):
    WHEAT = 'wheat', 'Wheat'
    RICE = 'rice', 'Rice'
    MAIZE = 'maize', 'Maize'
    SOYBEAN = 'soybean', 'Soybean'
    OTHER = 'other', 'Other'


PRODUCT_IMAGE_MAX_BYTES = 5 * 1024 * 1024


def validate_product_image_size(image):
    if image.size > PRODUCT_IMAGE_MAX_BYTES:
        raise ValidationError('Product images must be 5 MB or smaller.')


class Product(models.Model):
    """An agricultural commodity offered by a farmer to businesses."""

    farmer = models.ForeignKey(
        UserProfile,
        on_delete=models.CASCADE,
        related_name='products',
        limit_choices_to={'role': UserProfile.ROLE_FARMER},
    )
    name = models.CharField(max_length=200)
    category = models.CharField(
        max_length=20,
        choices=ProductCategory.choices,
    )
    other_category = models.CharField(max_length=100, blank=True)
    available_quantity = models.DecimalField(
        max_digits=14,
        decimal_places=2,
        validators=[MinValueValidator(Decimal('0.01'))],
    )
    unit = models.CharField(max_length=50)
    price_per_unit = models.DecimalField(
        max_digits=12,
        decimal_places=2,
        validators=[MinValueValidator(Decimal('0.01'))],
    )
    location = models.CharField(max_length=255)
    description = models.TextField(blank=True)
    image = models.ImageField(
        upload_to='products/%Y/%m/',
        blank=True,
        null=True,
        validators=[
            FileExtensionValidator(['jpg', 'jpeg', 'png']),
            validate_product_image_size,
        ],
    )
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(fields=['is_active', 'category']),
            models.Index(fields=['location']),
            models.Index(fields=['name']),
        ]
        constraints = [
            models.CheckConstraint(
                condition=Q(available_quantity__gt=0),
                name='product_available_quantity_positive',
            ),
            models.CheckConstraint(
                condition=Q(price_per_unit__gt=0),
                name='product_price_per_unit_positive',
            ),
            models.CheckConstraint(
                condition=(
                    (Q(category=ProductCategory.OTHER) & ~Q(other_category=''))
                    | (~Q(category=ProductCategory.OTHER) & Q(other_category=''))
                ),
                name='product_other_category_consistent',
            ),
        ]

    def __str__(self):
        return f"{self.name} - {self.farmer.user.username}"
