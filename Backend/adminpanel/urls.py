from django.urls import path

from api.models import UserProfile

from . import views

urlpatterns = [
    path('', views.dashboard, name='adminpanel_dashboard'),
    path('login/', views.AdminLoginView.as_view(), name='adminpanel_login'),
    path('logout/', views.logout_view, name='adminpanel_logout'),
    path(
        'farmers/',
        views.user_list,
        {'role': UserProfile.ROLE_FARMER},
        name='adminpanel_farmers',
    ),
    path(
        'businesses/',
        views.user_list,
        {'role': UserProfile.ROLE_BUSINESS},
        name='adminpanel_businesses',
    ),
    path(
        'users/<int:pk>/',
        views.user_detail,
        name='adminpanel_user_detail',
    ),
    path(
        'users/<int:pk>/status/',
        views.user_toggle_active,
        name='adminpanel_user_toggle_active',
    ),
    path('reports/', views.report_list, name='adminpanel_reports'),
    path(
        'reports/<int:pk>/',
        views.report_detail,
        name='adminpanel_report_detail',
    ),
    path(
        'reports/evidence/<int:pk>/',
        views.report_evidence,
        name='adminpanel_report_evidence',
    ),
    path('products/', views.product_list, name='adminpanel_products'),
    path(
        'products/<int:pk>/',
        views.product_detail,
        name='adminpanel_product_detail',
    ),
    path(
        'products/<int:pk>/status/',
        views.product_toggle_active,
        name='adminpanel_product_toggle_active',
    ),
    path('orders/', views.order_list, name='adminpanel_orders'),
    path(
        'orders/<int:pk>/',
        views.order_detail,
        name='adminpanel_order_detail',
    ),
]
