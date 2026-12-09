import json

from channels.db import database_sync_to_async
from channels.generic.websocket import AsyncWebsocketConsumer

from api.models import UserProfile
from .services import notification_group_name, unread_count


class NotificationConsumer(AsyncWebsocketConsumer):
    """Authenticated live stream of notification counts for one user."""

    async def connect(self):
        user = self.scope.get('user')
        profile = self.scope.get('profile')

        if not getattr(user, 'is_authenticated', False) or not profile:
            await self.close(code=4401)
            return

        if profile.role not in (
            UserProfile.ROLE_FARMER,
            UserProfile.ROLE_BUSINESS,
        ):
            await self.close(code=4401)
            return

        self.profile = profile
        self.group_name = notification_group_name(profile.pk)
        await self.channel_layer.group_add(self.group_name, self.channel_name)
        await self.accept()

        # Send the current count immediately so the badge is never stale.
        count = await database_sync_to_async(unread_count)(profile)
        await self.send(
            text_data=json.dumps(
                {
                    'type': 'notifications.update',
                    'unread_count': count,
                    'notification': None,
                }
            )
        )

    async def disconnect(self, close_code):
        group_name = getattr(self, 'group_name', None)
        if group_name:
            await self.channel_layer.group_discard(
                group_name,
                self.channel_name,
            )

    async def notifications_update(self, event):
        await self.send(
            text_data=json.dumps(
                {
                    'type': 'notifications.update',
                    'unread_count': event.get('unread_count', 0),
                    'notification': event.get('notification'),
                }
            )
        )
