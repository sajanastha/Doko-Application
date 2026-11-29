from django.contrib import admin

from .models import Product


@admin.register(Product)
class ProductAdmin(admin.ModelAdmin):
    list_display = (
        'name',
        'farmer',
        'category',
        'unit',
        'available_quantity',
        'price_per_unit',
        'is_active',
        'created_at',
    )
    list_filter = ('category', 'unit', 'is_active')
    search_fields = (
        'name',
        'description',
        'location',
        'farmer__user__username',
    )
    readonly_fields = ('created_at', 'updated_at')
