import re
from decimal import Decimal, InvalidOperation

from rest_framework import generics, status
from rest_framework.exceptions import ValidationError
from rest_framework.pagination import PageNumberPagination
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.permissions import SAFE_METHODS, IsAuthenticated
from rest_framework.response import Response

from config.throttling import (
    ProductCreateRateThrottle,
    ProductDetailRateThrottle,
    ProductListRateThrottle,
)
from .models import Product, ProductCategory
from .permissions import IsFarmer, IsFarmerOrBusiness, IsProductOwner
from .serializers import ProductDetailSerializer, ProductSerializer


PRODUCT_LIST_QUERY_PARAMS = {
    'page',
    'page_size',
    'format',
    'search',
    'category',
    'location',
    'min_price',
    'max_price',
    'min_quantity',
    'max_quantity',
    'min_available_quantity',
    'max_available_quantity',
}

PRICE_FIELD = Product._meta.get_field('price_per_unit')
QUANTITY_FIELD = Product._meta.get_field('available_quantity')

# Headroom over the widest plain representation of the model fields, so valid
# values (including short exponent notation) are accepted while runaway input
# is rejected before Decimal conversion.
MAX_DECIMAL_INPUT_LENGTH = max(
    PRICE_FIELD.max_digits, QUANTITY_FIELD.max_digits
) + 8

DECIMAL_INPUT_PATTERN = re.compile(
    r'^[+-]?(?:(?:\d+(?:\.\d*)?)|(?:\.\d+))(?:[eE][+-]?\d+)?$',
    re.ASCII,
)


class ProductPagination(PageNumberPagination):
    """Safe pagination for the public product listing endpoint."""

    page_size = 20
    page_size_query_param = 'page_size'
    max_page_size = 100


def _positive_int_param(params, name):
    value = params.get(name)
    if value in (None, ''):
        return None

    try:
        number = int(value)
    except (TypeError, ValueError):
        raise ValidationError({name: 'Must be a positive integer.'})

    if number < 1:
        raise ValidationError({name: 'Must be a positive integer.'})

    return number


def _decimal_maximum(field):
    """Largest value storable in a DecimalField with the supplied definition."""
    quantum = Decimal(1).scaleb(-field.decimal_places)
    return Decimal(10) ** (field.max_digits - field.decimal_places) - quantum


def _decimal_param(params, name, field):
    value = params.get(name)
    if value is None:
        return None

    value = str(value).strip()
    if not value:
        return None

    if len(value) > MAX_DECIMAL_INPUT_LENGTH:
        raise ValidationError(
            {name: f'Must be at most {MAX_DECIMAL_INPUT_LENGTH} characters.'}
        )

    try:
        number = Decimal(value)
    except (InvalidOperation, TypeError, ValueError):
        raise ValidationError({name: 'Must be a valid number.'})

    if not number.is_finite():
        raise ValidationError({name: 'Must be a finite number.'})

    if not DECIMAL_INPUT_PATTERN.fullmatch(value):
        raise ValidationError({name: 'Must be a valid number.'})

    if number < 0:
        raise ValidationError({name: 'Must be a non-negative number.'})

    maximum = _decimal_maximum(field)
    if number > maximum:
        raise ValidationError(
            {name: f'Must be less than or equal to {maximum:f}.'}
        )

    try:
        exponent = number.normalize().as_tuple().exponent
    except InvalidOperation:
        raise ValidationError({name: 'Must be a valid number.'})

    if exponent < -field.decimal_places:
        raise ValidationError(
            {name: f'Must have at most {field.decimal_places} decimal places.'}
        )

    return number


def _validate_range(min_value, max_value, min_name, max_name):
    if min_value is not None and max_value is not None and min_value > max_value:
        raise ValidationError(
            {min_name: f'{min_name} must be less than or equal to {max_name}.'}
        )


def _resolve_quantity_alias(params, primary_name, alias_name):
    primary_value = _decimal_param(params, primary_name, QUANTITY_FIELD)
    alias_value = _decimal_param(params, alias_name, QUANTITY_FIELD)

    if (
        primary_value is not None
        and alias_value is not None
        and primary_value != alias_value
    ):
        raise ValidationError(
            {
                primary_name: (
                    f'Use either {primary_name} or {alias_name}, '
                    'not both with different values.'
                )
            }
        )

    return primary_value if primary_value is not None else alias_value


class ProductListCreateView(generics.ListCreateAPIView):
    """Browse active products or create a product as a farmer."""

    serializer_class = ProductSerializer
    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]
    parser_classes = [MultiPartParser, FormParser, JSONParser]
    pagination_class = ProductPagination
    throttle_classes = [ProductListRateThrottle]

    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsAuthenticated(), IsFarmer()]
        return [IsAuthenticated(), IsFarmerOrBusiness()]

    def get_throttles(self):
        if self.request.method == 'POST':
            return [ProductCreateRateThrottle()]
        return [ProductListRateThrottle()]

    def _validated_list_filters(self):
        params = self.request.query_params

        unknown = sorted(set(params.keys()) - PRODUCT_LIST_QUERY_PARAMS)
        if unknown:
            allowed = ', '.join(sorted(PRODUCT_LIST_QUERY_PARAMS))
            raise ValidationError(
                {
                    'query_params': (
                        f'Unknown query parameter(s): {", ".join(unknown)}. '
                        f'Allowed parameters: {allowed}.'
                    )
                }
            )

        _positive_int_param(params, 'page')
        _positive_int_param(params, 'page_size')

        category = params.get('category')
        if category and category not in ProductCategory.values:
            allowed_categories = ', '.join(ProductCategory.values)
            raise ValidationError(
                {
                    'category': (
                        f'Invalid category. Choose one of: {allowed_categories}.'
                    )
                }
            )

        min_price = _decimal_param(params, 'min_price', PRICE_FIELD)
        max_price = _decimal_param(params, 'max_price', PRICE_FIELD)
        _validate_range(min_price, max_price, 'min_price', 'max_price')

        min_quantity = _resolve_quantity_alias(
            params, 'min_quantity', 'min_available_quantity'
        )
        max_quantity = _resolve_quantity_alias(
            params, 'max_quantity', 'max_available_quantity'
        )
        _validate_range(min_quantity, max_quantity, 'min_quantity', 'max_quantity')

        search = (params.get('search') or '').strip()

        return {
            'search': search or None,
            'category': category,
            'location': params.get('location'),
            'min_price': min_price,
            'max_price': max_price,
            'min_quantity': min_quantity,
            'max_quantity': max_quantity,
        }

    def get_queryset(self):
        queryset = (
            Product.objects.filter(is_active=True)
            .select_related('farmer__user')
            .order_by('-created_at', '-id')
        )

        if self.request.method != 'GET':
            return queryset

        filters = self._validated_list_filters()

        if filters['search']:
            queryset = queryset.filter(
                name__icontains=filters['search']
            )

        if filters['category']:
            queryset = queryset.filter(category=filters['category'])

        if filters['location']:
            queryset = queryset.filter(
                location__icontains=filters['location']
            )

        if filters['min_price'] is not None:
            queryset = queryset.filter(
                price_per_unit__gte=filters['min_price']
            )

        if filters['max_price'] is not None:
            queryset = queryset.filter(
                price_per_unit__lte=filters['max_price']
            )

        if filters['min_quantity'] is not None:
            queryset = queryset.filter(
                available_quantity__gte=filters['min_quantity']
            )

        if filters['max_quantity'] is not None:
            queryset = queryset.filter(
                available_quantity__lte=filters['max_quantity']
            )

        return queryset


class ProductDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Read a product; only the owning farmer may update or delete it."""

    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]
    parser_classes = [MultiPartParser, FormParser, JSONParser]
    throttle_classes = [ProductDetailRateThrottle]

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
