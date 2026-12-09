from django.urls import path

from .views import (
    ConversationDetailView,
    ConversationListCreateView,
    OtherParticipantProfileView,
    ConversationReadView,
    MessageListCreateView,
)

urlpatterns = [
    path(
        'conversations/',
        ConversationListCreateView.as_view(),
        name='chat-conversation-list-create',
    ),
    path(
        'conversations/<int:pk>/other-profile/',
        OtherParticipantProfileView.as_view(),
        name='chat-other-participant-profile',
    ),
    path(
        'conversations/<int:pk>/',
        ConversationDetailView.as_view(),
        name='chat-conversation-detail',
    ),
    path(
        'conversations/<int:pk>/messages/',
        MessageListCreateView.as_view(),
        name='chat-message-list-create',
    ),
    path(
        'conversations/<int:pk>/read/',
        ConversationReadView.as_view(),
        name='chat-conversation-read',
    ),
]
