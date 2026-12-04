from django.urls import path

from .views import (
    BusinessOrderListView,
    FarmerIncomingOrderListView,
    OrderAcceptView,
    OrderCancelView,
    OrderCompleteView,
    OrderCreateView,
    OrderDetailView,
    OrderRejectView,
)

urlpatterns = [
    path('', OrderCreateView.as_view(), name='order-create'),
    path(
        'my-orders/',
        BusinessOrderListView.as_view(),
        name='order-my-orders',
    ),
    path(
        'incoming/',
        FarmerIncomingOrderListView.as_view(),
        name='order-incoming',
    ),
    path('<int:pk>/', OrderDetailView.as_view(), name='order-detail'),
    path('<int:pk>/accept/', OrderAcceptView.as_view(), name='order-accept'),
    path('<int:pk>/reject/', OrderRejectView.as_view(), name='order-reject'),
    path('<int:pk>/cancel/', OrderCancelView.as_view(), name='order-cancel'),
    path(
        '<int:pk>/complete/',
        OrderCompleteView.as_view(),
        name='order-complete',
    ),
]
