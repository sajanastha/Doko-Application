from rest_framework.permissions import BasePermission

from api.models import UserProfile

# Reuse the users-module role permissions instead of duplicating role logic.
from users.permissions import IsBusiness, IsFarmer, IsFarmerOrBusiness  # noqa: F401


class IsOrderBuyer(BasePermission):
    """Allow access only to the business that placed the order."""

    message = 'You can only access orders you placed.'

    def has_object_permission(self, request, view, obj):
        profile = getattr(request.user, 'profile', None)
        return bool(
            profile
            and profile.role == UserProfile.ROLE_BUSINESS
            and profile.id == obj.buyer_id
        )


class IsOrderFarmer(BasePermission):
    """Allow access only to the farmer who owns the ordered product."""

    message = 'You can only manage orders for your own products.'

    def has_object_permission(self, request, view, obj):
        profile = getattr(request.user, 'profile', None)
        return bool(
            profile
            and profile.role == UserProfile.ROLE_FARMER
            and profile.id == obj.product.farmer_id
        )


class IsOrderParticipant(BasePermission):
    """Allow detail access to either the buyer or the owning farmer."""

    message = 'You are not a participant in this order.'

    def has_object_permission(self, request, view, obj):
        return IsOrderBuyer().has_object_permission(
            request, view, obj
        ) or IsOrderFarmer().has_object_permission(request, view, obj)
