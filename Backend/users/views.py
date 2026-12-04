from rest_framework import generics, status
from rest_framework.permissions import AllowAny, IsAdminUser, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView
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
    UserLoginSerializer,
)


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
    'TokenRefreshView',
]
