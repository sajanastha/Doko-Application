from django.contrib import admin

from .models import ProfileReport


@admin.register(ProfileReport)
class ProfileReportAdmin(admin.ModelAdmin):
    list_display = (
        'id',
        'reporter',
        'reported_user',
        'category',
        'status',
        'evidence_count',
        'created_at',
    )
    list_filter = ('status', 'category', 'created_at')
    search_fields = (
        'reporter__user__username',
        'reported_user__user__username',
        'description',
    )
    readonly_fields = (
        'reporter',
        'reported_user',
        'category',
        'description',
        'evidence_count',
        'created_at',
        'updated_at',
    )
    fields = (
        'reporter',
        'reported_user',
        'category',
        'description',
        'evidence_count',
        'status',
        'admin_notes',
        'reviewed_by',
        'reviewed_at',
        'created_at',
        'updated_at',
    )
    date_hierarchy = 'created_at'

    @admin.display(description='Evidence')
    def evidence_count(self, obj):
        return obj.evidence.count()
