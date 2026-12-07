from urllib.parse import parse_qs

from channels.db import database_sync_to_async
from channels.middleware import BaseMiddleware
from channels.security.websocket import OriginValidator
from django.contrib.auth.models import AnonymousUser
from rest_framework_simplejwt.authentication import JWTAuthentication
from rest_framework_simplejwt.exceptions import (
    AuthenticationFailed,
    TokenBackendError,
    TokenError,
)


def _first_value(values):
    if not values:
        return None
    return values[0].strip() or None


def extract_token(scope):
    """Read a JWT from the Authorization header or a query parameter."""

    for header_name, header_value in scope.get('headers', []):
        if header_name != b'authorization':
            continue

        parts = header_value.decode('latin1').split()
        if len(parts) == 2 and parts[0].lower() == 'bearer':
            return parts[1].strip() or None

    query = parse_qs(scope.get('query_string', b'').decode('latin1'))
    return (
        _first_value(query.get('token'))
        or _first_value(query.get('access_token'))
    )


@database_sync_to_async
def authenticate_token(raw_token):
    """Validate an access token and load the related user profile."""

    user = AnonymousUser()
    if raw_token:
        authentication = JWTAuthentication()
        encoded_token = (
            raw_token.encode() if isinstance(raw_token, str) else raw_token
        )
        try:
            validated_token = authentication.get_validated_token(encoded_token)
            user = authentication.get_user(validated_token)
        except (AuthenticationFailed, TokenError, TokenBackendError):
            user = AnonymousUser()

    profile = None
    if getattr(user, 'is_authenticated', False):
        profile = getattr(user, 'profile', None)

    return user, profile


class JWTAuthMiddleware(BaseMiddleware):
    """Authenticate a WebSocket connection using the existing JWT scheme."""

    async def __call__(self, scope, receive, send):
        scope = dict(scope)
        token = extract_token(scope)
        user, profile = await authenticate_token(token)
        scope['user'] = user
        scope['profile'] = profile
        return await super().__call__(scope, receive, send)


class OptionalOriginValidator:
    """Validate browser Origin headers without blocking native clients.

    Requests that do not send an Origin header (for example Flutter's
    WebSocket client) are authenticated by JWT instead.
    """

    def __init__(self, inner, allowed_origins):
        self.inner = inner
        self.validator = OriginValidator(inner, allowed_origins)

    async def __call__(self, scope, receive, send):
        has_origin = any(
            header_name == b'origin'
            for header_name, _ in scope.get('headers', [])
        )
        if not has_origin:
            return await self.inner(scope, receive, send)
        return await self.validator(scope, receive, send)
