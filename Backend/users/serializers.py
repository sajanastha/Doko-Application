from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from rest_framework import serializers
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer

from api.models import UserProfile

User = get_user_model()


class BaseRegistrationSerializer(serializers.ModelSerializer):
    """Shared validation for both registration types.

    The existing Django User model stays the authentication model. Only the
    already-existing api.UserProfile is extended with the role-specific data.
    """

    username = serializers.CharField(source='user.username', max_length=150)
    email = serializers.EmailField(source='user.email')
    password = serializers.CharField(
        write_only=True,
        min_length=8,
        style={'input_type': 'password'},
    )
    full_name = serializers.CharField(max_length=255)
    phone = serializers.CharField(max_length=15)
    role = serializers.CharField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)

    role_value = None

    class Meta:
        model = UserProfile
        fields = [
            'id',
            'username',
            'email',
            'password',
            'full_name',
            'phone',
            'role',
            'created_at',
        ]

    def validate_username(self, value):
        value = value.strip()
        if User.objects.filter(username__iexact=value).exists():
            raise serializers.ValidationError(
                'This username is already registered.'
            )
        return value

    def validate_email(self, value):
        value = value.strip().lower()
        if User.objects.filter(email__iexact=value).exists():
            raise serializers.ValidationError(
                'This email is already registered.'
            )
        return value

    def validate(self, attrs):
        password = attrs.get('password')
        user_data = attrs.get('user', {})

        if password:
            candidate = User(
                username=user_data.get('username', ''),
                email=user_data.get('email', ''),
            )
            try:
                validate_password(password, candidate)
            except DjangoValidationError as exc:
                raise serializers.ValidationError(
                    {'password': list(exc.messages)}
                )

        return attrs

    def create(self, validated_data):
        user_data = validated_data.pop('user')
        password = validated_data.pop('password')
        role = self.role_value or UserProfile.ROLE_FARMER

        user = User(username=user_data['username'], email=user_data['email'])
        user.set_password(password)  # secure hashing
        user.save()

        profile = UserProfile.objects.create(
            user=user,
            role=role,
            **validated_data,
        )
        return profile


class FarmerRegistrationSerializer(BaseRegistrationSerializer):
    role_value = UserProfile.ROLE_FARMER
    address = serializers.CharField(max_length=255)
    district = serializers.CharField(max_length=100)

    class Meta(BaseRegistrationSerializer.Meta):
        fields = BaseRegistrationSerializer.Meta.fields + [
            'address',
            'district',
        ]


class BusinessRegistrationSerializer(BaseRegistrationSerializer):
    role_value = UserProfile.ROLE_BUSINESS
    company_name = serializers.CharField(max_length=255)
    business_type = serializers.CharField(max_length=100)
    company_address = serializers.CharField(max_length=255)
    contact_number = serializers.CharField(max_length=20)

    class Meta(BaseRegistrationSerializer.Meta):
        fields = BaseRegistrationSerializer.Meta.fields + [
            'company_name',
            'business_type',
            'company_address',
            'contact_number',
        ]


class BaseProfileSerializer(serializers.ModelSerializer):
    username = serializers.CharField(source='user.username', read_only=True)
    email = serializers.EmailField(source='user.email', required=False)
    full_name = serializers.CharField(
        max_length=255, required=False, allow_blank=True
    )
    phone = serializers.CharField(
        max_length=15, required=False, allow_blank=True
    )
    role = serializers.CharField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)

    class Meta:
        model = UserProfile
        fields = [
            'id',
            'username',
            'email',
            'full_name',
            'phone',
            'role',
            'created_at',
        ]

    def validate_email(self, value):
        value = value.strip().lower()
        queryset = User.objects.filter(email__iexact=value)

        if self.instance:
            queryset = queryset.exclude(pk=self.instance.user_id)

        if queryset.exists():
            raise serializers.ValidationError(
                'This email is already registered.'
            )
        return value

    def update(self, instance, validated_data):
        user_data = validated_data.pop('user', {})

        if user_data:
            user = instance.user
            for attribute, value in user_data.items():
                setattr(user, attribute, value)
            user.save(update_fields=list(user_data.keys()))

        return super().update(instance, validated_data)


class FarmerProfileSerializer(BaseProfileSerializer):
    address = serializers.CharField(
        max_length=255, required=False, allow_blank=True
    )
    district = serializers.CharField(
        max_length=100, required=False, allow_blank=True
    )

    class Meta(BaseProfileSerializer.Meta):
        fields = BaseProfileSerializer.Meta.fields + [
            'address',
            'district',
        ]


class BusinessProfileSerializer(BaseProfileSerializer):
    company_name = serializers.CharField(
        max_length=255, required=False, allow_blank=True
    )
    business_type = serializers.CharField(
        max_length=100, required=False, allow_blank=True
    )
    company_address = serializers.CharField(
        max_length=255, required=False, allow_blank=True
    )
    contact_number = serializers.CharField(
        max_length=20, required=False, allow_blank=True
    )

    class Meta(BaseProfileSerializer.Meta):
        fields = BaseProfileSerializer.Meta.fields + [
            'company_name',
            'business_type',
            'company_address',
            'contact_number',
        ]


class AdminProfileSerializer(serializers.ModelSerializer):
    """Read-only representation used by admin-only endpoints."""

    username = serializers.CharField(source='user.username', read_only=True)
    email = serializers.EmailField(source='user.email', read_only=True)

    class Meta:
        model = UserProfile
        fields = [
            'id',
            'username',
            'email',
            'full_name',
            'phone',
            'role',
            'address',
            'district',
            'company_name',
            'business_type',
            'company_address',
            'contact_number',
            'created_at',
        ]


class UserLoginSerializer(TokenObtainPairSerializer):
    """JWT login accepting either username or email as the identifier."""

    email = serializers.EmailField(required=False)

    def __init__(self, *args, **kwargs):
        super().__init__(*args, **kwargs)
        # The identifier is resolved in validate(), so neither field is
        # strictly required before that point.
        self.fields[self.username_field].required = False

    @classmethod
    def get_token(cls, user):
        token = super().get_token(user)
        profile = getattr(user, 'profile', None)

        token['username'] = user.username
        token['role'] = getattr(profile, 'role', '')
        return token

    def validate(self, attrs):
        identifier = attrs.get(self.username_field)
        email = attrs.get('email')

        if not identifier:
            if not email:
                raise serializers.ValidationError(
                    {self.username_field: 'This field is required.'}
                )

            normalized_email = email.strip().lower()
            user = User.objects.filter(email__iexact=normalized_email).first()
            attrs[self.username_field] = (
                user.username if user else normalized_email
            )
        else:
            # Django's default username lookup is case-sensitive. Resolve a
            # case-insensitive match to the stored username so "farmer2" can
            # authenticate as "Farmer2" without changing JWT/auth rules.
            # Only resolve when the match is unambiguous.
            if not User.objects.filter(username=identifier).exists():
                matches = User.objects.filter(username__iexact=identifier)
                if matches.count() == 1:
                    attrs[self.username_field] = matches.first().username

        attrs.pop('email', None)
        data = super().validate(attrs)

        profile = getattr(self.user, 'profile', None)
        data['user'] = {
            'id': self.user.id,
            'username': self.user.username,
            'email': self.user.email,
            'role': getattr(profile, 'role', None),
        }
        return data
