from django.shortcuts import get_object_or_404
from django.utils import timezone
from rest_framework import generics, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from users.permissions import IsFarmerOrBusiness
from .models import Notification
from .serializers import NotificationSerializer
from .services import broadcast_unread, unread_count


class NotificationListView(generics.ListAPIView):
    """The current user's notifications, newest first."""

    serializer_class = NotificationSerializer
    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]

    def get_queryset(self):
        queryset = Notification.objects.filter(
            recipient=self.request.user.profile,
        ).select_related('actor', 'order', 'conversation')

        unread = (self.request.query_params.get('unread') or '').lower()
        if unread in {'1', 'true', 'yes'}:
            queryset = queryset.filter(is_read=False)
        return queryset


class NotificationUnreadCountView(APIView):
    """Return just the unread badge count for the current user."""

    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]

    def get(self, request, *args, **kwargs):
        return Response({'unread_count': unread_count(request.user.profile)})


class NotificationMarkReadView(APIView):
    """Mark one of the current user's notifications as read."""

    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]

    def post(self, request, pk, *args, **kwargs):
        notification = get_object_or_404(
            Notification,
            pk=pk,
            recipient=request.user.profile,
        )
        if not notification.is_read:
            notification.is_read = True
            notification.read_at = timezone.now()
            notification.save(update_fields=['is_read', 'read_at'])
            broadcast_unread(request.user.profile)

        return Response(NotificationSerializer(notification).data)


class NotificationMarkAllReadView(APIView):
    """Mark every unread notification of the current user as read."""

    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]

    def post(self, request, *args, **kwargs):
        marked = Notification.objects.filter(
            recipient=request.user.profile,
            is_read=False,
        ).update(is_read=True, read_at=timezone.now())
        broadcast_unread(request.user.profile)
        return Response(
            {'marked_read': marked, 'unread_count': 0},
            status=status.HTTP_200_OK,
        )
