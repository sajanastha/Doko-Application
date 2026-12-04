from django.contrib import admin

from .models import Order


@admin.register(Order)
class OrderAdmin(admin.ModelAdmin):
    list_display = (
        'id',
        'product',
        'buyer',
        'quantity',
        'unit',
        'total_price',
        'status',
        'created_at',
    )
    list_filter = ('status', 'unit', 'created_at')
    search_fields = (
        'product__name',
        'buyer__user__username',
        'product__farmer__user__username',
    )
    readonly_fields = (
        'unit_price',
        'total_price',
        'created_at',
        'updated_at',
        'decided_at',
    )
