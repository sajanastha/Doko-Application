from django.db import transaction
from django.utils import timezone
from rest_framework import generics, status
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from marketplace.models import Product
from users.permissions import IsBusiness, IsFarmer, IsFarmerOrBusiness
from .models import Order, OrderStatus
from .permissions import IsOrderBuyer, IsOrderFarmer, IsOrderParticipant
from .serializers import OrderCreateSerializer, OrderSerializer


def order_queryset():
    return Order.objects.select_related(
        'product',
        'product__farmer',
        'product__farmer__user',
        'buyer',
        'buyer__user',
    )


class StatusFilterMixin:
    """Optional `?status=` filtering for order list endpoints."""

    def filter_by_status(self, queryset):
        value = self.request.query_params.get('status')
        if not value:
            return queryset

        allowed_statuses = {choice.value for choice in OrderStatus}
        if value not in allowed_statuses:
            raise ValidationError({
                'status': (
                    'Invalid status. Expected one of: '
                    + ', '.join(sorted(allowed_statuses))
                    + '.'
                ),
            })
        return queryset.filter(status=value)


class OrderCreateView(generics.CreateAPIView):
    """Business-only endpoint for placing a new order."""

    serializer_class = OrderCreateSerializer
    permission_classes = [IsAuthenticated, IsBusiness]


class BusinessOrderListView(StatusFilterMixin, generics.ListAPIView):
    """Orders placed by the authenticated business."""

    serializer_class = OrderSerializer
    permission_classes = [IsAuthenticated, IsBusiness]

    def get_queryset(self):
        queryset = order_queryset().filter(buyer=self.request.user.profile)
        return self.filter_by_status(queryset)


class FarmerIncomingOrderListView(StatusFilterMixin, generics.ListAPIView):
    """Orders for products owned by the authenticated farmer."""

    serializer_class = OrderSerializer
    permission_classes = [IsAuthenticated, IsFarmer]

    def get_queryset(self):
        queryset = order_queryset().filter(
            product__farmer=self.request.user.profile
        )
        return self.filter_by_status(queryset)


class OrderDetailView(generics.RetrieveAPIView):
    """Order detail, visible only to the buyer or the owning farmer."""

    serializer_class = OrderSerializer
    permission_classes = [
        IsAuthenticated,
        IsFarmerOrBusiness,
        IsOrderParticipant,
    ]

    def get_queryset(self):
        return order_queryset()


class OrderActionView(generics.GenericAPIView):
    """Base class for status-changing order actions."""

    serializer_class = OrderSerializer
    http_method_names = ['post']

    def get_queryset(self):
        return order_queryset()

    def get_object(self):
        obj = super().get_object()
        self.check_object_permissions(self.request, obj)
        return obj

    @staticmethod
    def conflict(detail):
        return Response({'detail': detail}, status=status.HTTP_409_CONFLICT)

    def finish(self, order, new_status):
        order.status = new_status
        order.decided_at = timezone.now()
        order.save(update_fields=['status', 'decided_at', 'updated_at'])
        return Response(self.get_serializer(order).data)


class OrderAcceptView(OrderActionView):
    """Farmer accepts a pending order and stock is reduced atomically."""

    permission_classes = [IsAuthenticated, IsFarmer, IsOrderFarmer]

    def post(self, request, *args, **kwargs):
        obj = self.get_object()

        with transaction.atomic():
            order = Order.objects.select_for_update().get(pk=obj.pk)
            product = Product.objects.select_for_update().get(
                pk=order.product_id
            )

            if order.status != OrderStatus.PENDING:
                return self.conflict('Only pending orders can be accepted.')
            if not product.is_active:
                return self.conflict('This product is not active.')
            if order.quantity > product.available_quantity:
                return self.conflict('Insufficient stock to accept this order.')

            product.available_quantity -= order.quantity
            product.save(update_fields=['available_quantity', 'updated_at'])

            order.status = OrderStatus.ACCEPTED
            order.decided_at = timezone.now()
            order.save(update_fields=['status', 'decided_at', 'updated_at'])

        return Response(self.get_serializer(order).data)


class OrderRejectView(OrderActionView):
    """Farmer rejects a pending order. Stock is unchanged."""

    permission_classes = [IsAuthenticated, IsFarmer, IsOrderFarmer]

    def post(self, request, *args, **kwargs):
        obj = self.get_object()

        with transaction.atomic():
            order = Order.objects.select_for_update().get(pk=obj.pk)

            if order.status != OrderStatus.PENDING:
                return self.conflict('Only pending orders can be rejected.')

            return self.finish(order, OrderStatus.REJECTED)


class OrderCancelView(OrderActionView):
    """Buyer cancels a pending order. Stock is unchanged."""

    permission_classes = [IsAuthenticated, IsBusiness, IsOrderBuyer]

    def post(self, request, *args, **kwargs):
        obj = self.get_object()

        with transaction.atomic():
            order = Order.objects.select_for_update().get(pk=obj.pk)

            if order.status != OrderStatus.PENDING:
                return self.conflict('Only pending orders can be cancelled.')

            return self.finish(order, OrderStatus.CANCELLED)


class OrderCompleteView(OrderActionView):
    """Buyer confirms receipt of an accepted order."""

    permission_classes = [IsAuthenticated, IsBusiness, IsOrderBuyer]

    def post(self, request, *args, **kwargs):
        obj = self.get_object()

        with transaction.atomic():
            order = Order.objects.select_for_update().get(pk=obj.pk)

            if order.status != OrderStatus.ACCEPTED:
                return self.conflict('Only accepted orders can be completed.')

            return self.finish(order, OrderStatus.COMPLETED)
