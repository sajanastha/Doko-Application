import hashlib
import logging
import os
import secrets
from datetime import timedelta

from django.conf import settings
from django.contrib.auth.password_validation import validate_password
from django.core.exceptions import ValidationError as DjangoValidationError
from django.core.mail import send_mail
from django.db import transaction
from django.utils import timezone
from django.utils.module_loading import import_string
from rest_framework import generics, status
from rest_framework.permissions import AllowAny, IsAdminUser, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView
from django.contrib.auth import get_user_model
from rest_framework_simplejwt.exceptions import TokenError
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.views import (
    TokenObtainPairView,
    TokenRefreshView as SimpleJWTTokenRefreshView,
)

from api.models import UserProfile
from config.throttling import (
    LoginRateThrottle,
    LogoutRateThrottle,
    PasswordResetConfirmRateThrottle,
    PasswordResetRequestRateThrottle,
    RegistrationRateThrottle,
    TokenRefreshRateThrottle,
)
from .permissions import IsBusiness, IsFarmer, IsFarmerOrBusiness
from .serializers import (
    AdminProfileSerializer,
    BusinessProfileSerializer,
    BusinessRegistrationSerializer,
    FarmerProfileSerializer,
    FarmerRegistrationSerializer,
    ProfileSetupSerializer,
    UserLoginSerializer,
)
from .models import PasswordResetToken
from .password_reset_serializers import (
    PasswordResetConfirmSerializer,
    PasswordResetRequestSerializer,
)

User = get_user_model()
logger = logging.getLogger(__name__)
PASSWORD_RESET_TOKEN_TTL = int(
    os.environ.get('DJANGO_PASSWORD_RESET_TTL_SECONDS', '3600')
)


def _email_setting_bool(name, default):
    value = os.environ.get(name)
    if value is None:
        return default
    return value.strip().lower() in {'1', 'true', 'yes', 'on'}


class FarmerRegisterView(generics.CreateAPIView):
    """Register a farmer account. Role is fixed by the endpoint."""

    serializer_class = FarmerRegistrationSerializer
    permission_classes = [AllowAny]
    throttle_classes = [RegistrationRateThrottle]


class BusinessRegisterView(generics.CreateAPIView):
    """Register a business/company account. Role is fixed by the endpoint."""

    serializer_class = BusinessRegistrationSerializer
    permission_classes = [AllowAny]
    throttle_classes = [RegistrationRateThrottle]


class LoginView(TokenObtainPairView):
    """Return JWT access and refresh tokens plus basic user information."""

    serializer_class = UserLoginSerializer
    throttle_classes = [LoginRateThrottle]


class PasswordResetRequestView(generics.GenericAPIView):
    """Issue a short-lived reset code without disclosing account existence."""

    serializer_class = PasswordResetRequestSerializer
    permission_classes = [AllowAny]
    throttle_classes = [PasswordResetRequestRateThrottle]

    def post(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        email = serializer.validated_data['email']
        user = User.objects.filter(
            email__iexact=email,
            is_active=True,
        ).order_by('pk').first()

        if user is not None and user.email:
            now = timezone.now()
            raw_token = secrets.token_urlsafe(32)
            digest = hashlib.sha256(raw_token.encode('utf-8')).hexdigest()
            with transaction.atomic():
                PasswordResetToken.objects.filter(
                    user=user,
                    used_at__isnull=True,
                ).update(used_at=now)
                PasswordResetToken.objects.create(
                    user=user,
                    token_digest=digest,
                    expires_at=now + timedelta(
                        seconds=PASSWORD_RESET_TOKEN_TTL
                    ),
                )

            expiry_minutes = max(1, PASSWORD_RESET_TOKEN_TTL // 60)
            message = (
                'A password reset was requested for your DOKO account.\n\n'
                f'Your one-time reset code is:\n{raw_token}\n\n'
                f'This code expires in {expiry_minutes} minutes and can only '
                'be used once. If you did not request this, ignore this email.'
            )
            try:
                host = os.environ.get('DJANGO_EMAIL_HOST', '')
                backend = os.environ.get('DJANGO_EMAIL_BACKEND')
                if not backend:
                    configured_backend = getattr(
                        settings,
                        'EMAIL_BACKEND',
                        'django.core.mail.backends.smtp.EmailBackend',
                    )
                    if configured_backend != (
                        'django.core.mail.backends.smtp.EmailBackend'
                    ):
                        backend = configured_backend
                    elif host or getattr(settings, 'IS_PRODUCTION', False):
                        backend = 'django.core.mail.backends.smtp.EmailBackend'
                    else:
                        backend = 'django.core.mail.backends.console.EmailBackend'
                email_backend = import_string(backend)
                connection = email_backend(
                    host=host or None,
                    port=int(os.environ.get('DJANGO_EMAIL_PORT', '587')),
                    username=os.environ.get('DJANGO_EMAIL_HOST_USER', ''),
                    password=os.environ.get('DJANGO_EMAIL_HOST_PASSWORD', ''),
                    use_tls=_email_setting_bool('DJANGO_EMAIL_USE_TLS', True),
                    use_ssl=_email_setting_bool('DJANGO_EMAIL_USE_SSL', False),
                    timeout=int(os.environ.get('DJANGO_EMAIL_TIMEOUT', '10')),
                )
                send_mail(
                    'Reset your DOKO password',
                    message,
                    os.environ.get(
                        'DJANGO_DEFAULT_FROM_EMAIL',
                        settings.DEFAULT_FROM_EMAIL,
                    ),
                    [user.email],
                    connection=connection,
                    fail_silently=False,
                )
            except Exception:
                # Keep the response indistinguishable for known and unknown
                # addresses, and never log the address or token.
                logger.exception('Password reset email delivery failed.')

        return Response(
            {
                'detail': (
                    'If an account exists for that email, password reset '
                    'instructions have been sent.'
                )
            },
            status=status.HTTP_202_ACCEPTED,
        )


class PasswordResetConfirmView(generics.GenericAPIView):
    serializer_class = PasswordResetConfirmSerializer
    permission_classes = [AllowAny]
    throttle_classes = [PasswordResetConfirmRateThrottle]

    def post(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        raw_token = serializer.validated_data['token']
        new_password = serializer.validated_data['new_password']
        digest = hashlib.sha256(raw_token.encode('utf-8')).hexdigest()
        now = timezone.now()

        with transaction.atomic():
            reset_token = (
                PasswordResetToken.objects.select_for_update()
                .select_related('user')
                .filter(token_digest=digest)
                .first()
            )
            if (
                reset_token is None
                or reset_token.used_at is not None
                or reset_token.expires_at <= now
                or not reset_token.user.is_active
            ):
                return Response(
                    {'token': 'This reset code is invalid or has expired.'},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            try:
                validate_password(new_password, reset_token.user)
            except DjangoValidationError as exc:
                return Response(
                    {'new_password': list(exc.messages)},
                    status=status.HTTP_400_BAD_REQUEST,
                )

            reset_token.user.set_password(new_password)
            reset_token.user.save(update_fields=['password'])
            PasswordResetToken.objects.filter(
                user=reset_token.user,
                used_at__isnull=True,
            ).update(used_at=now)

        return Response(
            {'detail': 'Your password has been reset. You can now log in.'},
            status=status.HTTP_200_OK,
        )


class TokenRefreshView(SimpleJWTTokenRefreshView):
    """Refresh JWT tokens with IP-based throttling."""

    throttle_classes = [TokenRefreshRateThrottle]


class LogoutView(APIView):
    """Blacklist the supplied refresh token."""

    permission_classes = [IsAuthenticated]
    throttle_classes = [LogoutRateThrottle]

    def post(self, request, *args, **kwargs):
        refresh_token = request.data.get('refresh')

        if not refresh_token:
            return Response(
                {'detail': 'A refresh token is required.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            token = RefreshToken(refresh_token)
            token.blacklist()
        except (TokenError, ValueError, TypeError):
            return Response(
                {'detail': 'Invalid, expired or already blacklisted refresh token.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        return Response(
            {'detail': 'Successfully logged out.'},
            status=status.HTTP_205_RESET_CONTENT,
        )


class ProfileView(generics.RetrieveUpdateAPIView):
    """Retrieve/update the authenticated user's own profile.

    The serializer is selected from the stored role, so a farmer can never
    read or write business-only fields through this endpoint, and vice versa.
    """

    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]

    def get_serializer_class(self):
        if self.serializer_class is not None:
            return self.serializer_class

        role = getattr(self.request.user.profile, 'role', None)
        if role == UserProfile.ROLE_FARMER:
            return FarmerProfileSerializer
        return BusinessProfileSerializer

    def get_object(self):
        return self.request.user.profile


class ProfileSetupView(APIView):
    """Create the one-time role profile for an authenticated legacy account."""

    permission_classes = [IsAuthenticated]

    def get(self, request, *args, **kwargs):
        profile = UserProfile.objects.filter(user=request.user).first()
        return Response(
            {
                'role': profile.role if profile else None,
                'username': request.user.username,
            }
        )

    @transaction.atomic
    def post(self, request, *args, **kwargs):
        User.objects.select_for_update().get(pk=request.user.pk)
        if UserProfile.objects.filter(user=request.user).exists():
            return Response(
                {'detail': 'A profile has already been created for this account.'},
                status=status.HTTP_409_CONFLICT,
            )

        serializer = ProfileSetupSerializer(
            data=request.data,
            context={'request': request},
        )
        serializer.is_valid(raise_exception=True)
        profile = serializer.save(user=request.user)

        profile_serializer = (
            FarmerProfileSerializer
            if profile.role == UserProfile.ROLE_FARMER
            else BusinessProfileSerializer
        )
        return Response(
            profile_serializer(profile, context={'request': request}).data,
            status=status.HTTP_201_CREATED,
        )


class FarmerProfileView(ProfileView):
    """Farmer-only profile endpoint."""

    permission_classes = [IsAuthenticated, IsFarmer]
    serializer_class = FarmerProfileSerializer


class BusinessProfileView(ProfileView):
    """Business-only profile endpoint."""

    permission_classes = [IsAuthenticated, IsBusiness]
    serializer_class = BusinessProfileSerializer


class AdminProfileListView(generics.ListAPIView):
    """Admin-only read-only overview of all role profiles."""

    serializer_class = AdminProfileSerializer
    permission_classes = [IsAdminUser]
    queryset = UserProfile.objects.select_related('user').all().order_by(
        '-created_at'
    )


__all__ = [
    'AdminProfileListView',
    'BusinessProfileView',
    'BusinessRegisterView',
    'FarmerProfileView',
    'FarmerRegisterView',
    'LoginView',
    'LogoutView',
    'ProfileView',
    'ProfileSetupView',
    'TokenRefreshView',
]
