from rest_framework import serializers

from api.models import UserProfile

from .models import ProfileReport, ReportCategory


class ReportCreateSerializer(serializers.Serializer):
    reported_user = serializers.PrimaryKeyRelatedField(
        queryset=UserProfile.objects.all()
    )
    category = serializers.ChoiceField(choices=ReportCategory.choices)
    description = serializers.CharField(
        max_length=2000,
        min_length=10,
        trim_whitespace=True,
    )

    def validate_reported_user(self, value):
        if value.role not in (
            UserProfile.ROLE_FARMER,
            UserProfile.ROLE_BUSINESS,
        ):
            raise serializers.ValidationError(
                'Reports can only be filed against farmer or business profiles.'
            )

        reporter = getattr(self.context['request'].user, 'profile', None)
        if reporter and reporter.pk == value.pk:
            raise serializers.ValidationError('You cannot report your own profile.')
        return value

    def create(self, validated_data):
        reporter = self.context['request'].user.profile
        return ProfileReport.objects.create(
            reporter=reporter,
            **validated_data,
        )


class ReportSerializer(serializers.ModelSerializer):
    reporter_username = serializers.CharField(
        source='reporter.user.username',
        read_only=True,
    )
    reported_user_username = serializers.CharField(
        source='reported_user.user.username',
        read_only=True,
    )
    reported_user_role = serializers.CharField(
        source='reported_user.role',
        read_only=True,
    )
    evidence_count = serializers.IntegerField(read_only=True)

    class Meta:
        model = ProfileReport
        fields = [
            'id',
            'reporter',
            'reporter_username',
            'reported_user',
            'reported_user_username',
            'reported_user_role',
            'category',
            'description',
            'status',
            'evidence_count',
            'created_at',
            'updated_at',
        ]
        read_only_fields = fields
