from django.contrib.auth import get_user_model
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from django.core.validators import FileExtensionValidator
from rest_framework import serializers
from rest_framework_simplejwt.serializers import TokenObtainPairSerializer

from api.models import UserProfile, validate_profile_image_size

User = get_user_model()
PROFILE_IMAGE_VALIDATORS = [
    FileExtensionValidator(['jpg', 'jpeg', 'png']),
    validate_profile_image_size,
]


def validate_phone_number(value, max_digits=15):
    allowed_characters = set('0123456789+()- ')
    digits = [character for character in value if character.isdigit()]
    if (
        not value
        or any(character not in allowed_characters for character in value)
        or not 7 <= len(digits) <= max_digits
    ):
        raise serializers.ValidationError(
            'Enter a valid phone number with 7 to '
            f'{max_digits} digits.'
        )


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

    def validate_phone(self, value):
        validate_phone_number(value)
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
    farm_name = serializers.CharField(
        max_length=255, required=False, allow_blank=True
    )
    products_produced = serializers.CharField(
        required=False, allow_blank=True, style={'base_template': 'textarea.html'}
    )
    product_categories = serializers.CharField(
        required=False, allow_blank=True, style={'base_template': 'textarea.html'}
    )
    farmer_description = serializers.CharField(
        required=False, allow_blank=True, style={'base_template': 'textarea.html'}
    )
    farmer_image = serializers.ImageField(
        required=False, allow_null=True, validators=PROFILE_IMAGE_VALIDATORS
    )

    class Meta(BaseRegistrationSerializer.Meta):
        fields = BaseRegistrationSerializer.Meta.fields + [
            'address',
            'district',
            'farm_name',
            'products_produced',
            'product_categories',
            'farmer_description',
            'farmer_image',
        ]


class BusinessRegistrationSerializer(BaseRegistrationSerializer):
    role_value = UserProfile.ROLE_BUSINESS
    company_name = serializers.CharField(max_length=255)
    business_type = serializers.CharField(max_length=100)
    company_address = serializers.CharField(max_length=255)
    contact_number = serializers.CharField(max_length=20)
    products_interested = serializers.CharField(
        required=False, allow_blank=True, style={'base_template': 'textarea.html'}
    )
    business_description = serializers.CharField(
        required=False, allow_blank=True, style={'base_template': 'textarea.html'}
    )
    business_image = serializers.ImageField(
        required=False, allow_null=True, validators=PROFILE_IMAGE_VALIDATORS
    )

    class Meta(BaseRegistrationSerializer.Meta):
        fields = BaseRegistrationSerializer.Meta.fields + [
            'company_name',
            'business_type',
            'company_address',
            'contact_number',
            'products_interested',
            'business_description',
            'business_image',
        ]

    def validate_contact_number(self, value):
        validate_phone_number(value, max_digits=20)
        return value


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
    cover_image = serializers.ImageField(
        required=False,
        allow_null=True,
        validators=PROFILE_IMAGE_VALIDATORS,
    )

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
            'cover_image',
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

    def validate_phone(self, value):
        if value:
            validate_phone_number(value)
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
    farm_name = serializers.CharField(
        max_length=255, required=False, allow_blank=True
    )
    products_produced = serializers.CharField(required=False, allow_blank=True)
    product_categories = serializers.CharField(required=False, allow_blank=True)
    farmer_description = serializers.CharField(required=False, allow_blank=True)
    farmer_image = serializers.ImageField(
        required=False, allow_null=True, validators=PROFILE_IMAGE_VALIDATORS
    )

    class Meta(BaseProfileSerializer.Meta):
        fields = BaseProfileSerializer.Meta.fields + [
            'address',
            'district',
            'farm_name',
            'products_produced',
            'product_categories',
            'farmer_description',
            'farmer_image',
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
    products_interested = serializers.CharField(required=False, allow_blank=True)
    business_description = serializers.CharField(
        required=False, allow_blank=True
    )
    business_image = serializers.ImageField(
        required=False, allow_null=True, validators=PROFILE_IMAGE_VALIDATORS
    )

    class Meta(BaseProfileSerializer.Meta):
        fields = BaseProfileSerializer.Meta.fields + [
            'company_name',
            'business_type',
            'company_address',
            'contact_number',
            'products_interested',
            'business_description',
            'business_image',
        ]

    def validate_contact_number(self, value):
        if value:
            validate_phone_number(value, max_digits=20)
        return value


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
            'farm_name',
            'products_produced',
            'product_categories',
            'farmer_description',
            'farmer_image',
            'company_name',
            'business_type',
            'company_address',
            'contact_number',
            'products_interested',
            'business_description',
            'business_image',
            'created_at',
        ]


class ProfileSetupSerializer(serializers.ModelSerializer):
    role = serializers.ChoiceField(choices=UserProfile.ROLE_CHOICES)
    full_name = serializers.CharField(max_length=255)
    phone = serializers.CharField(max_length=15)
    address = serializers.CharField(max_length=255, required=False, allow_blank=True)
    district = serializers.CharField(max_length=100, required=False, allow_blank=True)
    farm_name = serializers.CharField(max_length=255, required=False, allow_blank=True)
    products_produced = serializers.CharField(required=False, allow_blank=True)
    product_categories = serializers.CharField(required=False, allow_blank=True)
    farmer_description = serializers.CharField(required=False, allow_blank=True)
    farmer_image = serializers.ImageField(
        required=False, allow_null=True, validators=PROFILE_IMAGE_VALIDATORS
    )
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
    products_interested = serializers.CharField(required=False, allow_blank=True)
    business_description = serializers.CharField(
        required=False, allow_blank=True
    )
    business_image = serializers.ImageField(
        required=False, allow_null=True, validators=PROFILE_IMAGE_VALIDATORS
    )

    class Meta:
        model = UserProfile
        fields = [
            'role',
            'full_name',
            'phone',
            'address',
            'district',
            'farm_name',
            'products_produced',
            'product_categories',
            'farmer_description',
            'farmer_image',
            'company_name',
            'business_type',
            'company_address',
            'contact_number',
            'products_interested',
            'business_description',
            'business_image',
        ]

    def validate(self, attrs):
        role = attrs['role']
        required_fields = (
            ('address', 'district', 'farm_name')
            if role == UserProfile.ROLE_FARMER
            else (
                'company_name',
                'business_type',
                'company_address',
                'contact_number',
            )
        )
        missing = [
            field for field in required_fields if not attrs.get(field, '').strip()
        ]
        if missing:
            raise serializers.ValidationError(
                {field: 'This field is required.' for field in missing}
            )

        incompatible_fields = (
            (
                'company_name',
                'business_type',
                'company_address',
                'contact_number',
                'business_image',
            )
            if role == UserProfile.ROLE_FARMER
            else ('address', 'district', 'farm_name', 'farmer_image')
        )
        supplied = [
            field
            for field in incompatible_fields
            if attrs.get(field) not in (None, '')
        ]
        if supplied:
            raise serializers.ValidationError(
                {field: 'This field does not apply to the selected profile type.' for field in supplied}
            )

        return attrs

    def validate_phone(self, value):
        validate_phone_number(value)
        return value

    def validate_contact_number(self, value):
        if value:
            validate_phone_number(value, max_digits=20)
        return value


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
