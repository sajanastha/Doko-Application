from decimal import Decimal

from rest_framework import serializers

from api.models import UserProfile
from .models import Product, ProductCategory


class ProductSerializer(serializers.ModelSerializer):
    """Create/update representation of a product.

    The farmer/owner is always derived from the authenticated user and is
    read-only, so clients cannot reassign a product to another profile.
    """

    farmer = serializers.PrimaryKeyRelatedField(read_only=True)
    farmer_username = serializers.CharField(
        source='farmer.user.username', read_only=True
    )

    class Meta:
        model = Product
        fields = [
            'id',
            'farmer',
            'farmer_username',
            'name',
            'category',
            'other_category',
            'available_quantity',
            'unit',
            'price_per_unit',
            'location',
            'description',
            'is_active',
            'created_at',
            'updated_at',
        ]

    def validate(self, attrs):
        instance = getattr(self, 'instance', None)

        category = attrs.get('category')
        if category is None and instance:
            category = instance.category

        other_category = attrs.get('other_category')
        if other_category is None and instance:
            other_category = instance.other_category
        other_category = (other_category or '').strip()

        if category == ProductCategory.OTHER and not other_category:
            raise serializers.ValidationError(
                {
                    'other_category': (
                        'This field is required when category is "other".'
                    )
                }
            )

        if category and category != ProductCategory.OTHER:
            attrs['other_category'] = ''

        quantity = attrs.get('available_quantity')
        if quantity is not None and quantity <= Decimal('0'):
            raise serializers.ValidationError(
                {'available_quantity': 'Must be greater than zero.'}
            )

        price = attrs.get('price_per_unit')
        if price is not None and price <= Decimal('0'):
            raise serializers.ValidationError(
                {'price_per_unit': 'Must be greater than zero.'}
            )

        return attrs

    def create(self, validated_data):
        user = self.context['request'].user
        profile = getattr(user, 'profile', None)

        if not profile or profile.role != UserProfile.ROLE_FARMER:
            raise serializers.ValidationError(
                {'detail': 'Only farmer accounts can create products.'}
            )

        validated_data.pop('farmer', None)
        return Product.objects.create(farmer=profile, **validated_data)


class ProductDetailSerializer(ProductSerializer):
    """Detail representation including farmer contact/profile information."""

    farmer_info = serializers.SerializerMethodField()

    class Meta(ProductSerializer.Meta):
        fields = ProductSerializer.Meta.fields + ['farmer_info']

    def get_farmer_info(self, obj):
        profile = obj.farmer
        user = profile.user
        return {
            'id': profile.id,
            'username': user.username,
            'full_name': profile.full_name,
            'phone': profile.phone,
            'address': profile.address,
            'district': profile.district,
        }
