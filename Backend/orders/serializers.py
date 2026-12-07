from decimal import Decimal

from django.db import transaction
from rest_framework import serializers

from api.models import UserProfile
from marketplace.models import Product
from .models import Order


class OrderSerializer(serializers.ModelSerializer):
    """Read-only representation of an order."""

    product_name = serializers.CharField(source='product.name', read_only=True)
    buyer = serializers.PrimaryKeyRelatedField(read_only=True)
    buyer_username = serializers.CharField(
        source='buyer.user.username', read_only=True
    )
    farmer = serializers.IntegerField(source='product.farmer_id', read_only=True)
    farmer_username = serializers.CharField(
        source='product.farmer.user.username', read_only=True
    )

    class Meta:
        model = Order
        fields = [
            'id',
            'product',
            'product_name',
            'buyer',
            'buyer_username',
            'farmer',
            'farmer_username',
            'quantity',
            'unit',
            'unit_price',
            'total_price',
            'status',
            'note',
            'created_at',
            'updated_at',
            'decided_at',
        ]
        read_only_fields = fields


class OrderCreateSerializer(serializers.ModelSerializer):
    """Create an order. All sensitive fields are derived on the server."""

    product = serializers.PrimaryKeyRelatedField(
        queryset=Product.objects.all(),
    )
    quantity = serializers.DecimalField(
        max_digits=14,
        decimal_places=2,
        min_value=Decimal('0.01'),
    )
    note = serializers.CharField(required=False, allow_blank=True)

    product_name = serializers.CharField(source='product.name', read_only=True)
    buyer = serializers.PrimaryKeyRelatedField(read_only=True)
    buyer_username = serializers.CharField(
        source='buyer.user.username', read_only=True
    )
    farmer = serializers.IntegerField(source='product.farmer_id', read_only=True)
    farmer_username = serializers.CharField(
        source='product.farmer.user.username', read_only=True
    )
    unit = serializers.CharField(read_only=True)
    unit_price = serializers.DecimalField(
        max_digits=12, decimal_places=2, read_only=True
    )
    total_price = serializers.DecimalField(
        max_digits=20, decimal_places=2, read_only=True
    )
    status = serializers.CharField(read_only=True)
    created_at = serializers.DateTimeField(read_only=True)
    updated_at = serializers.DateTimeField(read_only=True)
    decided_at = serializers.DateTimeField(read_only=True)

    class Meta:
        model = Order
        fields = [
            'id',
            'product',
            'product_name',
            'buyer',
            'buyer_username',
            'farmer',
            'farmer_username',
            'quantity',
            'unit',
            'unit_price',
            'total_price',
            'status',
            'note',
            'created_at',
            'updated_at',
            'decided_at',
        ]

    def validate_product(self, value):
        if not value.is_active:
            raise serializers.ValidationError('This product is not available.')
        return value

    def validate(self, attrs):
        product = attrs.get('product')
        quantity = attrs.get('quantity')

        if product and quantity is not None and quantity > product.available_quantity:
            raise serializers.ValidationError(
                {'quantity': 'Requested quantity exceeds available stock.'}
            )

        return attrs

    def create(self, validated_data):
        user = self.context['request'].user
        profile = getattr(user, 'profile', None)

        if not profile or profile.role != UserProfile.ROLE_BUSINESS:
            raise serializers.ValidationError(
                {'detail': 'Only business accounts can place orders.'}
            )

        product_id = validated_data['product'].pk
        quantity = validated_data['quantity']
        note = validated_data.get('note', '')

        # Lock the product row so price/availability cannot change between the
        # validation check and the price snapshot.
        with transaction.atomic():
            product = Product.objects.select_for_update().get(pk=product_id)

            if not product.is_active:
                raise serializers.ValidationError(
                    {'product': 'This product is not available.'}
                )
            if quantity > product.available_quantity:
                raise serializers.ValidationError(
                    {'quantity': 'Requested quantity exceeds available stock.'}
                )

            order = Order.objects.create(
                buyer=profile,
                product=product,
                quantity=quantity,
                unit=product.unit,
                unit_price=product.price_per_unit,
                note=note,
            )

        return order
