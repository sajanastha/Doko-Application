from functools import wraps

from django.contrib.auth.views import redirect_to_login
from django.core.exceptions import PermissionDenied
from django.urls import reverse


def staff_required(view_func):
    """Allow only active Django staff accounts to reach a view."""

    @wraps(view_func)
    def wrapper(request, *args, **kwargs):
        user = request.user
        if not user.is_authenticated:
            return redirect_to_login(
                request.get_full_path(),
                reverse('adminpanel_login'),
            )
        if not (user.is_active and (user.is_staff or user.is_superuser)):
            raise PermissionDenied
        return view_func(request, *args, **kwargs)

    return wrapper
