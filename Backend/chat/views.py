from django.db.models import Q
from django.shortcuts import get_object_or_404
from rest_framework import generics, status
from rest_framework.pagination import PageNumberPagination
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from config.throttling import (
    ChatConversationCreateRateThrottle,
    ChatConversationListRateThrottle,
    ChatMessageRateThrottle,
    ChatReadRateThrottle,
)
from users.permissions import IsFarmerOrBusiness
from .models import Conversation, Message
from .permissions import IsConversationParticipant
from .serializers import (
    ChatConversationCreateSerializer,
    ChatConversationSerializer,
    ChatMessageCreateSerializer,
    ChatMessageSerializer,
)
from .services import create_message, mark_conversation_read


class MessagePagination(PageNumberPagination):
    page_size = 20
    page_size_query_param = 'page_size'
    max_page_size = 100


def conversation_queryset():
    return Conversation.objects.select_related(
        'farmer__user',
        'business__user',
        'product',
        'order',
    )


class ConversationListCreateView(generics.ListCreateAPIView):
    """List the current user's conversations or start one."""

    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]

    def get_queryset(self):
        profile = self.request.user.profile
        return conversation_queryset().filter(
            Q(farmer=profile) | Q(business=profile)
        )

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return ChatConversationCreateSerializer
        return ChatConversationSerializer

    def get_throttles(self):
        if self.request.method == 'POST':
            return [ChatConversationCreateRateThrottle()]
        return [ChatConversationListRateThrottle()]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        conversation = serializer.save()

        output = ChatConversationSerializer(
            conversation,
            context=self.get_serializer_context(),
        )
        headers = self.get_success_headers(output.data)
        response_status = (
            status.HTTP_201_CREATED
            if getattr(serializer, 'created', True)
            else status.HTTP_200_OK
        )
        return Response(
            output.data,
            status=response_status,
            headers=headers,
        )


class ConversationDetailView(generics.RetrieveAPIView):
    """Read a single conversation in which the current user participates."""

    serializer_class = ChatConversationSerializer
    permission_classes = [
        IsAuthenticated,
        IsFarmerOrBusiness,
        IsConversationParticipant,
    ]
    throttle_classes = [ChatReadRateThrottle]
    queryset = conversation_queryset()


class MessageListCreateView(generics.ListCreateAPIView):
    """Paginated message history and REST message sending."""

    permission_classes = [
        IsAuthenticated,
        IsFarmerOrBusiness,
        IsConversationParticipant,
    ]
    pagination_class = MessagePagination

    def get_conversation(self):
        conversation = get_object_or_404(
            Conversation,
            pk=self.kwargs['pk'],
        )
        self.check_object_permissions(self.request, conversation)
        return conversation

    def get_queryset(self):
        conversation = self.get_conversation()
        return Message.objects.filter(
            conversation=conversation
        ).select_related('sender__user')

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return ChatMessageCreateSerializer
        return ChatMessageSerializer

    def get_throttles(self):
        if self.request.method == 'POST':
            return [ChatMessageRateThrottle()]
        return [ChatReadRateThrottle()]

    def create(self, request, *args, **kwargs):
        conversation = self.get_conversation()
        serializer = ChatMessageCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        message = create_message(
            conversation,
            request.user.profile,
            serializer.validated_data['content'],
        )
        output = ChatMessageSerializer(message)
        return Response(output.data, status=status.HTTP_201_CREATED)


class ConversationReadView(generics.GenericAPIView):
    """Mark all messages from the other participant as read."""

    permission_classes = [
        IsAuthenticated,
        IsFarmerOrBusiness,
        IsConversationParticipant,
    ]
    throttle_classes = [ChatReadRateThrottle]
    queryset = conversation_queryset()

    def post(self, request, *args, **kwargs):
        conversation = self.get_object()
        message_ids, read_at = mark_conversation_read(
            conversation,
            request.user.profile,
        )
        return Response(
            {
                'conversation': conversation.pk,
                'marked_read': len(message_ids),
                'message_ids': message_ids,
                'read_at': read_at.isoformat(),
            },
            status=status.HTTP_200_OK,
        )
