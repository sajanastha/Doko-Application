from rest_framework import serializers

from users.public import public_profile_data
from .models import Notification


class NotificationSerializer(serializers.ModelSerializer):
    """Read-only notification payload for the mobile app."""

    type = serializers.CharField(source='notification_type', read_only=True)
    order = serializers.PrimaryKeyRelatedField(read_only=True)
    conversation = serializers.PrimaryKeyRelatedField(read_only=True)
    actor = serializers.SerializerMethodField()

    class Meta:
        model = Notification
        fields = [
            'id',
            'type',
            'title',
            'body',
            'is_read',
            'read_at',
            'created_at',
            'order',
            'conversation',
            'actor',
        ]
        read_only_fields = fields

    def get_actor(self, obj):
        if obj.actor_id is None:
            return None
        return public_profile_data(obj.actor)
