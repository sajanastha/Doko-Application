from django.db import models
from django.contrib.auth.models import User
from django.core.exceptions import ValidationError
from django.core.validators import FileExtensionValidator


PROFILE_IMAGE_MAX_BYTES = 5 * 1024 * 1024


def validate_profile_image_size(image):
    if image.size > PROFILE_IMAGE_MAX_BYTES:
        raise ValidationError('Profile images must be 5 MB or smaller.')


class UserProfile(models.Model):

    ROLE_FARMER = 'farmer'
    ROLE_BUSINESS = 'business'

    ROLE_CHOICES = [
        (ROLE_FARMER, 'Farmer'),
        (ROLE_BUSINESS, 'Business'),
    ]

    user = models.OneToOneField(
        User,
        on_delete=models.CASCADE,
        related_name='profile'
    )

    role = models.CharField(
        max_length=20,
        choices=ROLE_CHOICES
    )

    phone = models.CharField(
        max_length=15,
        blank=True
    )

    # Farmer profile fields.
    full_name = models.CharField(
        max_length=255,
        blank=True
    )
    address = models.CharField(
        max_length=255,
        blank=True
    )
    district = models.CharField(
        max_length=100,
        blank=True
    )
    farm_name = models.CharField(max_length=255, blank=True)
    products_produced = models.TextField(blank=True)
    product_categories = models.TextField(blank=True)
    farmer_description = models.TextField(blank=True)
    farmer_image = models.ImageField(
        upload_to='profiles/farmers/%Y/%m/',
        blank=True,
        null=True,
        validators=[
            FileExtensionValidator(['jpg', 'jpeg', 'png']),
            validate_profile_image_size,
        ],
    )

    # Business/company profile fields.
    company_name = models.CharField(
        max_length=255,
        blank=True
    )
    business_type = models.CharField(
        max_length=100,
        blank=True
    )
    company_address = models.CharField(
        max_length=255,
        blank=True
    )
    contact_number = models.CharField(
        max_length=20,
        blank=True
    )
    products_interested = models.TextField(blank=True)
    business_description = models.TextField(blank=True)
    business_image = models.ImageField(
        upload_to='profiles/businesses/%Y/%m/',
        blank=True,
        null=True,
        validators=[
            FileExtensionValidator(['jpg', 'jpeg', 'png']),
            validate_profile_image_size,
        ],
    )
    cover_image = models.ImageField(
        upload_to='profiles/covers/%Y/%m/',
        blank=True,
        null=True,
        validators=[
            FileExtensionValidator(['jpg', 'jpeg', 'png']),
            validate_profile_image_size,
        ],
    )
    profile_picture = models.ImageField(
        upload_to='profiles/profile/%Y/%m/',
        blank=True,
        null=True,
        validators=[
            FileExtensionValidator(['jpg', 'jpeg', 'png', 'webp']),
            validate_profile_image_size,
        ],
    )

    created_at = models.DateTimeField(auto_now_add=True)

    @property
    def is_farmer(self):
        return self.role == self.ROLE_FARMER

    @property
    def is_business(self):
        return self.role == self.ROLE_BUSINESS

    def __str__(self):
        return f"{self.user.username} - {self.role}"
