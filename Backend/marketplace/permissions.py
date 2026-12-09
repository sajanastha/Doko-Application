from rest_framework.permissions import BasePermission

from api.models import UserProfile

# Reuse the users-module role permissions instead of duplicating them.
from users.permissions import IsFarmer, IsFarmerOrBusiness  # noqa: F401


def can_view_farmer_contact_details(user, farmer_profile):
    """Whether ``user`` may see a farmer's private contact information.

    Businesses need the farmer's name, phone number and address to discuss a
    product or order. Farmers may always see their own profile data, but must
    not be able to browse another farmer's contact details through products.
    """

    if not getattr(user, 'is_authenticated', False) or not farmer_profile:
        return False

    viewer_profile = getattr(user, 'profile', None)
    if not viewer_profile:
        return False

    if viewer_profile.pk == farmer_profile.pk:
        return True

    return viewer_profile.role == UserProfile.ROLE_BUSINESS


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
