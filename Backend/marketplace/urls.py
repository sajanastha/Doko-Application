from django.urls import path

from .views import MyProductsView, ProductDetailView, ProductListCreateView

urlpatterns = [
    path(
        'products/',
        ProductListCreateView.as_view(),
        name='product-list-create',
    ),
    path(
        'products/<int:pk>/',
        ProductDetailView.as_view(),
        name='product-detail',
    ),
    path('my-products/', MyProductsView.as_view(), name='my-products'),
]
