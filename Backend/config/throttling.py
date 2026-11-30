from rest_framework.throttling import SimpleRateThrottle, UserRateThrottle


class POSTOnlyThrottleMixin:
    """Skip throttling for non-POST requests to these POST-only endpoints."""

    def allow_request(self, request, view):
        if request.method != 'POST':
            return True
        return super().allow_request(request, view)


class IPRateThrottle(POSTOnlyThrottleMixin, SimpleRateThrottle):
    """Throttle by client IP even when a request carries authentication."""

    def get_cache_key(self, request, view):
        ident = self.get_ident(request)
        if not ident:
            return None

        return self.cache_format % {'scope': self.scope, 'ident': ident}


class LoginRateThrottle(IPRateThrottle):
    scope = 'login'


class TokenRefreshRateThrottle(IPRateThrottle):
    scope = 'token_refresh'


class RegistrationRateThrottle(IPRateThrottle):
    scope = 'register'


class LogoutRateThrottle(POSTOnlyThrottleMixin, UserRateThrottle):
    scope = 'logout'
