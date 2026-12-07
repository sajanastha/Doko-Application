from rest_framework.permissions import BasePermission

from api.models import UserProfile


def _role_for_request(request):
    """Return the authenticated user's profile role, or None if unavailable."""
    user = getattr(request, 'user', None)
    if not user or not user.is_authenticated:
        return None

    profile = getattr(user, 'profile', None)
    return getattr(profile, 'role', None)


class IsFarmer(BasePermission):
    """Allow access only to users with a farmer profile."""

    message = 'This endpoint is available to farmer accounts only.'

    def has_permission(self, request, view):
        return _role_for_request(request) == UserProfile.ROLE_FARMER


class IsBusiness(BasePermission):
    """Allow access only to users with a business profile."""

    message = 'This endpoint is available to business accounts only.'

    def has_permission(self, request, view):
        return _role_for_request(request) == UserProfile.ROLE_BUSINESS


class IsFarmerOrBusiness(BasePermission):
    """Allow access only to users with a complete farmer or business profile."""

    message = 'A complete farmer or business profile is required.'

    def has_permission(self, request, view):
        return _role_for_request(request) in (
            UserProfile.ROLE_FARMER,
            UserProfile.ROLE_BUSINESS,
        )
