from django.db import models
from django.contrib.auth.models import User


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

    created_at = models.DateTimeField(auto_now_add=True)

    @property
    def is_farmer(self):
        return self.role == self.ROLE_FARMER

    @property
    def is_business(self):
        return self.role == self.ROLE_BUSINESS

    def __str__(self):
        return f"{self.user.username} - {self.role}"
