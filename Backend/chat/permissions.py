from rest_framework.permissions import BasePermission


class IsConversationParticipant(BasePermission):
    """Allow access only to the farmer or business in a conversation."""

    message = 'You are not a participant in this conversation.'

    def has_object_permission(self, request, view, obj):
        profile = getattr(request.user, 'profile', None)
        conversation = getattr(obj, 'conversation', obj)
        return conversation.has_participant(profile)
