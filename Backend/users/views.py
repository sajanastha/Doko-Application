from rest_framework import generics, status
from rest_framework.permissions import AllowAny, IsAdminUser, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView
from django.db import transaction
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

User = get_user_model()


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
