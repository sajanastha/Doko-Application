from django.db import IntegrityError, transaction
from rest_framework import serializers

from api.models import UserProfile
from marketplace.models import Product
from orders.models import Order
from .models import CHAT_MESSAGE_MAX_LENGTH, Conversation, Message
from .services import create_message
from .validation import normalize_message_content


class ChatParticipantSerializer(serializers.ModelSerializer):
    """Minimal participant information safe to share inside a conversation."""

    username = serializers.CharField(source='user.username', read_only=True)
    display_name = serializers.SerializerMethodField()
    profile_image = serializers.SerializerMethodField()

    class Meta:
        model = UserProfile
        fields = ['id', 'username', 'role', 'display_name', 'profile_image']
        read_only_fields = fields

    def get_display_name(self, obj):
        if obj.role == UserProfile.ROLE_BUSINESS:
            return obj.company_name or obj.full_name or obj.user.username
        return obj.full_name or obj.user.username

    def get_profile_image(self, obj):
        image = obj.farmer_image if obj.role == UserProfile.ROLE_FARMER else obj.business_image
        if not image:
            return None
        request = self.context.get('request')
        url = image.url
        return request.build_absolute_uri(url) if request else url


class ChatMessageSerializer(serializers.ModelSerializer):
    sender = ChatParticipantSerializer(read_only=True)
    sender_id = serializers.IntegerField(read_only=True)
    sent_at = serializers.DateTimeField(source='created_at', read_only=True)
    is_read = serializers.SerializerMethodField()

    class Meta:
        model = Message
        fields = [
            'id',
            'conversation',
            'sender',
            'sender_id',
            'content',
            'sent_at',
            'created_at',
            'read_at',
            'is_read',
        ]
        read_only_fields = fields

    def get_is_read(self, obj):
        return obj.is_read


class ChatMessageCreateSerializer(serializers.Serializer):
    content = serializers.CharField(
        max_length=CHAT_MESSAGE_MAX_LENGTH,
        allow_blank=False,
        trim_whitespace=True,
    )

    def validate_content(self, value):
        try:
            return normalize_message_content(value)
        except ValueError as exc:
            raise serializers.ValidationError(str(exc))


class ChatConversationSerializer(serializers.ModelSerializer):
    """Read representation of a conversation and its latest activity."""

    farmer = ChatParticipantSerializer(read_only=True)
    business = ChatParticipantSerializer(read_only=True)
    other_participant = serializers.SerializerMethodField()
    product_name = serializers.SerializerMethodField()
    last_message = serializers.SerializerMethodField()
    unread_count = serializers.SerializerMethodField()

    class Meta:
        model = Conversation
        fields = [
            'id',
            'farmer',
            'business',
            'other_participant',
            'product',
            'product_name',
            'order',
            'created_at',
            'updated_at',
            'last_message',
            'unread_count',
        ]
        read_only_fields = fields

    def _current_profile(self):
        request = self.context.get('request')
        user = getattr(request, 'user', None)
        return getattr(user, 'profile', None)

    def get_other_participant(self, obj):
        profile = self._current_profile()
        if not profile:
            return None

        if profile.pk == obj.farmer_id:
            other = obj.business
        elif profile.pk == obj.business_id:
            other = obj.farmer
        else:
            return None

        return ChatParticipantSerializer(
            other,
            context=self.context,
        ).data

    def get_product_name(self, obj):
        return obj.product.name if obj.product_id else None

    def get_last_message(self, obj):
        message = obj.messages.select_related('sender__user').first()
        if message is None:
            return None
        return ChatMessageSerializer(message).data

    def get_unread_count(self, obj):
        profile = self._current_profile()
        if not profile or not obj.has_participant(profile):
            return 0
        return obj.messages.filter(read_at__isnull=True).exclude(
            sender=profile
        ).count()


class ChatConversationCreateSerializer(serializers.Serializer):
    """Create or return the single conversation for a participant context."""

    participant = serializers.PrimaryKeyRelatedField(
        queryset=UserProfile.objects.select_related('user').all(),
    )
    product = serializers.PrimaryKeyRelatedField(
        queryset=Product.objects.select_related('farmer').all(),
        required=False,
        allow_null=True,
    )
    order = serializers.PrimaryKeyRelatedField(
        queryset=Order.objects.select_related('product').all(),
        required=False,
        allow_null=True,
    )
    message = serializers.CharField(
        max_length=CHAT_MESSAGE_MAX_LENGTH,
        required=False,
        allow_blank=False,
        trim_whitespace=True,
    )

    def validate(self, attrs):
        request = self.context.get('request')
        actor = getattr(getattr(request, 'user', None), 'profile', None)
        if not actor:
            raise serializers.ValidationError(
                {'detail': 'A complete farmer or business profile is required.'}
            )

        participant = attrs['participant']
        if participant.pk == actor.pk:
            raise serializers.ValidationError(
                {'participant': 'You cannot start a conversation with yourself.'}
            )

        required_participant_role = {
            UserProfile.ROLE_FARMER: UserProfile.ROLE_BUSINESS,
            UserProfile.ROLE_BUSINESS: UserProfile.ROLE_FARMER,
        }.get(actor.role)

        if not required_participant_role:
            raise serializers.ValidationError(
                {'detail': 'Only farmers and businesses can use chat.'}
            )

        if participant.role != required_participant_role:
            raise serializers.ValidationError(
                {
                    'participant': (
                        'Conversations must be between one farmer and one '
                        'business.'
                    )
                }
            )

        if actor.role == UserProfile.ROLE_FARMER:
            farmer, business = actor, participant
        else:
            farmer, business = participant, actor

        order = attrs.get('order')
        product = attrs.get('product')

        if order:
            if order.buyer_id != business.pk:
                raise serializers.ValidationError(
                    {'order': 'This order does not belong to this business.'}
                )
            if order.product.farmer_id != farmer.pk:
                raise serializers.ValidationError(
                    {'order': 'This order does not belong to this farmer.'}
                )
            if product and product.pk != order.product_id:
                raise serializers.ValidationError(
                    {'product': 'The product must match the referenced order.'}
                )
            product = order.product
            attrs['product'] = product

        if product and product.farmer_id != farmer.pk:
            raise serializers.ValidationError(
                {'product': 'This product does not belong to this farmer.'}
            )

        if 'message' in attrs:
            try:
                attrs['message'] = normalize_message_content(attrs['message'])
            except ValueError as exc:
                raise serializers.ValidationError({'message': str(exc)})

        attrs['farmer'] = farmer
        attrs['business'] = business
        return attrs

    def create(self, validated_data):
        participant = validated_data.pop('participant')
        del participant

        farmer = validated_data.pop('farmer')
        business = validated_data.pop('business')
        product = validated_data.get('product')
        order = validated_data.get('order')
        message_content = validated_data.pop('message', None)

        created = False
        try:
            with transaction.atomic():
                conversation, created = Conversation.objects.get_or_create(
                    farmer=farmer,
                    business=business,
                    product=product,
                    defaults={'order': order},
                )

                if not created and order and conversation.order_id is None:
                    conversation.order = order
                    conversation.save(update_fields=['order', 'updated_at'])
        except IntegrityError:
            conversation = Conversation.objects.get(
                farmer=farmer,
                business=business,
                product=product,
            )
            created = False

        self.created = created
        self.message = None

        if message_content:
            self.message = create_message(
                conversation,
                self.context['request'].user.profile,
                message_content,
            )

        return conversation
