from django.urls import path

from .views import (
    AdminProfileListView,
    BusinessProfileView,
    BusinessRegisterView,
    FarmerProfileView,
    FarmerRegisterView,
    LoginView,
    LogoutView,
    PasswordResetConfirmView,
    PasswordResetRequestView,
    ProfileView,
    ProfileSetupView,
    TokenRefreshView,
)

urlpatterns = [
    path('register/farmer/', FarmerRegisterView.as_view(), name='farmer-register'),
    path(
        'register/business/',
        BusinessRegisterView.as_view(),
        name='business-register',
    ),
    path('login/', LoginView.as_view(), name='login'),
    path(
        'password-reset/',
        PasswordResetRequestView.as_view(),
        name='password-reset-request',
    ),
    path(
        'password-reset/confirm/',
        PasswordResetConfirmView.as_view(),
        name='password-reset-confirm',
    ),
    path('token/refresh/', TokenRefreshView.as_view(), name='token-refresh'),
    path('logout/', LogoutView.as_view(), name='logout'),
    path('profile/setup/', ProfileSetupView.as_view(), name='profile-setup'),
    path('profile/', ProfileView.as_view(), name='profile'),
    path('farmer/profile/', FarmerProfileView.as_view(), name='farmer-profile'),
    path(
        'business/profile/',
        BusinessProfileView.as_view(),
        name='business-profile',
    ),
    path(
        'admin/profiles/',
        AdminProfileListView.as_view(),
        name='admin-profiles',
    ),
]
