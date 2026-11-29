from rest_framework import generics, status
from rest_framework.permissions import SAFE_METHODS, IsAuthenticated
from rest_framework.response import Response

from .models import Product
from .permissions import IsFarmer, IsFarmerOrBusiness, IsProductOwner
from .serializers import ProductDetailSerializer, ProductSerializer


class ProductListCreateView(generics.ListCreateAPIView):
    """Browse active products or create a product as a farmer."""

    serializer_class = ProductSerializer
    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]

    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated(), IsFarmer()]
        return [IsAuthenticated(), IsFarmerOrBusiness()]

    def get_queryset(self):
        queryset = Product.objects.filter(is_active=True).select_related(
            'farmer__user'
        )

        params = self.request.query_params

        search = params.get('search')
        if search:
            queryset = queryset.filter(name__icontains=search)

        category = params.get('category')
        if category:
            queryset = queryset.filter(category=category)

        location = params.get('location')
        if location:
            queryset = queryset.filter(location__icontains=location)

        return queryset


class ProductDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Read a product; only the owning farmer may update or delete it."""

    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]

    def get_permissions(self):
        if self.request.method in SAFE_METHODS:
            return [IsAuthenticated(), IsFarmerOrBusiness()]
        return [IsAuthenticated(), IsFarmer(), IsProductOwner()]

    def get_serializer_class(self):
        if self.request.method in SAFE_METHODS:
            return ProductDetailSerializer
        return ProductSerializer

    def get_queryset(self):
        return Product.objects.all().select_related('farmer__user')

    def get_object(self):
        obj = super().get_object()

        profile = getattr(self.request.user, 'profile', None)
        is_owner = bool(profile and obj.farmer_id == profile.id)

        if not obj.is_active and not is_owner:
            self.permission_denied(
                self.request, message='This product is not available.'
            )

        return obj

    def destroy(self, request, *args, **kwargs):
        product = self.get_object()

        # Order history must be preserved. Farmers should deactivate products
        # instead of permanently deleting them once orders exist.
        if product.orders.exists():
            return Response(
                {
                    'detail': (
                        'This product has order history and cannot be deleted. '
                        'Deactivate it instead.'
                    )
                },
                status=status.HTTP_409_CONFLICT,
            )

        return super().destroy(request, *args, **kwargs)


class MyProductsView(generics.ListAPIView):
    """Farmer-only list of their own products, including inactive ones."""

    serializer_class = ProductSerializer
    permission_classes = [IsAuthenticated, IsFarmer]

    def get_queryset(self):
        return Product.objects.filter(
            farmer=self.request.user.profile
        ).select_related('farmer__user')
