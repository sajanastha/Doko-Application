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


class PasswordResetRequestRateThrottle(IPRateThrottle):
    scope = 'password_reset_request'
    rate = '3/hour'

    def get_rate(self):
        return self.rate


class PasswordResetConfirmRateThrottle(IPRateThrottle):
    scope = 'password_reset_confirm'
    rate = '10/hour'

    def get_rate(self):
        return self.rate


class TokenRefreshRateThrottle(IPRateThrottle):
    scope = 'token_refresh'


class RegistrationRateThrottle(IPRateThrottle):
    scope = 'register'


class LogoutRateThrottle(POSTOnlyThrottleMixin, UserRateThrottle):
    scope = 'logout'


class ProductListRateThrottle(UserRateThrottle):
    """Limit product browsing per authenticated user."""

    scope = 'product_list'


class ProductDetailRateThrottle(UserRateThrottle):
    """Limit product detail requests per authenticated user."""

    scope = 'product_detail'


class ProductCreateRateThrottle(UserRateThrottle):
    """Limit product creation per farmer account."""

    scope = 'product_create'


class ChatConversationListRateThrottle(UserRateThrottle):
    """Limit conversation history reads per participant."""

    scope = 'chat_conversation_list'


class ChatConversationCreateRateThrottle(UserRateThrottle):
    """Limit conversation creation per participant."""

    scope = 'chat_conversation_create'


class ChatMessageRateThrottle(UserRateThrottle):
    """Limit REST message sending per participant."""

    scope = 'chat_message'


class ChatReadRateThrottle(UserRateThrottle):
    """Limit message-history and read-status requests per participant."""

    scope = 'chat_read'
