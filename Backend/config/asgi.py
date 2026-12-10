"""
ASGI config for the DOKO backend.

It exposes HTTP through Django and authenticated WebSocket chat through
Django Channels.
"""

import os

from django.core.asgi import get_asgi_application

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'config.settings')

# Initialise Django before importing modules that touch models or auth.
django_asgi_application = get_asgi_application()

from channels.routing import ProtocolTypeRouter, URLRouter  # noqa: E402
from django.conf import settings  # noqa: E402

from chat.middleware import (  # noqa: E402
    JWTAuthMiddleware,
    OptionalOriginValidator,
)
from chat.routing import websocket_urlpatterns as chat_websocket_urlpatterns  # noqa: E402
from notifications.routing import (  # noqa: E402
    websocket_urlpatterns as notification_websocket_urlpatterns,
)

websocket_application = JWTAuthMiddleware(
    URLRouter(chat_websocket_urlpatterns + notification_websocket_urlpatterns)
)
if settings.CHAT_ALLOWED_ORIGINS:
    websocket_application = OptionalOriginValidator(
        websocket_application,
        settings.CHAT_ALLOWED_ORIGINS,
    )

application = ProtocolTypeRouter(
    {
        'http': django_asgi_application,
        'websocket': websocket_application,
    }
)
