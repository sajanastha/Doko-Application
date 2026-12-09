from api.models import UserProfile


def profile_image_url(image):
    """Return the stored URL for an ImageField, or None when empty."""
    if not image:
        return None
    try:
        return image.url
    except ValueError:
        return None


def profile_display_name(profile):
    """User-facing name for a profile, role aware."""
    if profile is None:
        return ''
    if profile.role == UserProfile.ROLE_BUSINESS:
        return profile.company_name or profile.full_name or profile.user.username
    return profile.full_name or profile.user.username


def public_profile_data(profile):
    """Public identity shared between the two parties of a chat or an order.

    Deliberately excludes email and phone numbers. Address-like fields are the
    business/shop or farm address the counterparty needs to fulfil an order.
    """
    if profile is None:
        return {}

    return {
        'id': profile.id,
        'username': profile.user.username,
        'role': profile.role,
        'display_name': profile_display_name(profile),
        'full_name': profile.full_name,
        'profile_picture': profile_image_url(profile.profile_picture),
        'cover_image': profile_image_url(profile.cover_image),
        'district': profile.district,
        'address': profile.address,
        'company_name': profile.company_name,
        'business_type': profile.business_type,
        'company_address': profile.company_address,
    }
