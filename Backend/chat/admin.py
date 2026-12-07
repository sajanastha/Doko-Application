from django.contrib import admin

from .models import Conversation, Message


@admin.register(Conversation)
class ConversationAdmin(admin.ModelAdmin):
    list_display = (
        'id',
        'farmer',
        'business',
        'product',
        'order',
        'created_at',
        'updated_at',
    )
    list_select_related = ('farmer__user', 'business__user', 'product', 'order')
    search_fields = (
        'farmer__user__username',
        'farmer__user__email',
        'business__user__username',
        'business__user__email',
        'product__name',
    )
    raw_id_fields = ('farmer', 'business', 'product', 'order')
    readonly_fields = ('created_at', 'updated_at')
    date_hierarchy = 'created_at'


@admin.register(Message)
class MessageAdmin(admin.ModelAdmin):
    list_display = (
        'id',
        'conversation',
        'sender',
        'created_at',
        'read_at',
    )
    list_select_related = ('conversation', 'sender__user')
    search_fields = (
        'conversation__farmer__user__username',
        'conversation__business__user__username',
        'sender__user__username',
        'content',
    )
    raw_id_fields = ('conversation', 'sender')
    readonly_fields = ('created_at', 'read_at')
    date_hierarchy = 'created_at'
