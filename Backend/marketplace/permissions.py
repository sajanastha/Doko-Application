from rest_framework.permissions import BasePermission

from api.models import UserProfile

# Reuse the users-module role permissions instead of duplicating them.
from users.permissions import IsFarmer, IsFarmerOrBusiness  # noqa: F401


class IsProductOwner(BasePermission):
    """Allow writes only to the farmer who owns the product."""

    message = 'You can only modify or delete your own products.'

    def has_object_permission(self, request, view, obj):
        profile = getattr(request.user, 'profile', None)
        return bool(
            profile
            and profile.role == UserProfile.ROLE_FARMER
            and obj.farmer_id == profile.id
        )
