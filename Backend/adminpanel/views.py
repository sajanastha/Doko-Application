import mimetypes

from django.contrib import messages
from django.contrib.auth import logout as auth_logout
from django.contrib.auth.views import LoginView
from django.core.paginator import Paginator
from django.db.models import Count, Q
from django.http import FileResponse, Http404
from django.shortcuts import get_object_or_404, redirect, render
from django.urls import reverse
from django.utils import timezone
from django.views.decorators.http import require_POST

from api.models import UserProfile
from marketplace.models import Product, ProductCategory
from orders.models import Order, OrderStatus
from reports.models import (
    ProfileReport,
    ReportCategory,
    ReportEvidence,
    ReportStatus,
)

from .decorators import staff_required
from .forms import AdminAuthenticationForm, ReportReviewForm

ROLE_META = {
    UserProfile.ROLE_FARMER: {
        'label': 'Farmers',
        'singular': 'Farmer',
        'nav': 'farmers',
    },
    UserProfile.ROLE_BUSINESS: {
        'label': 'Businesses',
        'singular': 'Business',
        'nav': 'businesses',
    },
}


class AdminLoginView(LoginView):
    """Dedicated staff login. Regular farmer/business accounts are rejected."""

    template_name = 'adminpanel/login.html'
    authentication_form = AdminAuthenticationForm

    def dispatch(self, request, *args, **kwargs):
        if (
            request.user.is_authenticated
            and request.user.is_active
            and (request.user.is_staff or request.user.is_superuser)
        ):
            return redirect('adminpanel_dashboard')
        return super().dispatch(request, *args, **kwargs)

    def form_valid(self, form):
        user = form.get_user()
        if not (
            user.is_active
            and (user.is_staff or user.is_superuser)
        ):
            form.add_error(
                None,
                'Only authorized DOKO staff accounts can sign in here.',
            )
            return self.form_invalid(form)

        response = super().form_valid(form)
        self.request.session.set_expiry(60 * 60 * 8)
        return response

    def get_success_url(self):
        return self.get_redirect_url() or reverse('adminpanel_dashboard')


@staff_required
@require_POST
def logout_view(request):
    auth_logout(request)
    return redirect('adminpanel_login')


def _paginate(request, queryset, per_page=20):
    return Paginator(queryset, per_page).get_page(request.GET.get('page'))


@staff_required
def dashboard(request):
    profiles = UserProfile.objects.select_related('user')
    stats = {
        'farmers_total': profiles.filter(
            role=UserProfile.ROLE_FARMER
        ).count(),
        'farmers_active': profiles.filter(
            role=UserProfile.ROLE_FARMER,
            user__is_active=True,
        ).count(),
        'businesses_total': profiles.filter(
            role=UserProfile.ROLE_BUSINESS
        ).count(),
        'businesses_active': profiles.filter(
            role=UserProfile.ROLE_BUSINESS,
            user__is_active=True,
        ).count(),
        'products_total': Product.objects.count(),
        'products_active': Product.objects.filter(is_active=True).count(),
        'orders_total': Order.objects.count(),
        'reports_total': ProfileReport.objects.count(),
        'reports_pending': ProfileReport.objects.filter(
            status=ReportStatus.PENDING
        ).count(),
        'reports_in_review': ProfileReport.objects.filter(
            status=ReportStatus.UNDER_REVIEW
        ).count(),
        'reports_resolved': ProfileReport.objects.filter(
            status=ReportStatus.RESOLVED
        ).count(),
        'reports_dismissed': ProfileReport.objects.filter(
            status=ReportStatus.DISMISSED
        ).count(),
    }

    order_status_counts = {
        row['status']: row['count']
        for row in Order.objects.values('status').annotate(count=Count('id'))
    }
    report_status_counts = {
        row['status']: row['count']
        for row in ProfileReport.objects.values('status').annotate(
            count=Count('id')
        )
    }

    recent_reports = (
        ProfileReport.objects.select_related(
            'reporter__user',
            'reported_user__user',
        )
        .order_by('-created_at')[:5]
    )
    recent_orders = (
        Order.objects.select_related(
            'product',
            'product__farmer__user',
            'buyer__user',
        )
        .order_by('-created_at')[:5]
    )

    report_status_rows = [
        {
            'status': value,
            'label': label,
            'count': report_status_counts.get(value, 0),
        }
        for value, label in ReportStatus.choices
    ]
    order_status_rows = [
        {
            'status': value,
            'label': label,
            'count': order_status_counts.get(value, 0),
        }
        for value, label in OrderStatus.choices
    ]

    return render(
        request,
        'adminpanel/dashboard.html',
        {
            'active_nav': 'dashboard',
            'stats': stats,
            'report_status_rows': report_status_rows,
            'order_status_rows': order_status_rows,
            'recent_reports': recent_reports,
            'recent_orders': recent_orders,
        },
    )


@staff_required
def user_list(request, role):
    role_meta = ROLE_META.get(role)
    if role_meta is None:
        raise Http404

    queryset = UserProfile.objects.select_related('user').filter(role=role)

    query = request.GET.get('q', '').strip()
    if query:
        queryset = queryset.filter(
            Q(user__username__icontains=query)
            | Q(user__email__icontains=query)
            | Q(full_name__icontains=query)
            | Q(company_name__icontains=query)
            | Q(phone__icontains=query)
        )

    status_filter = request.GET.get('status', '').strip()
    if status_filter == 'active':
        queryset = queryset.filter(user__is_active=True)
    elif status_filter == 'inactive':
        queryset = queryset.filter(user__is_active=False)

    page_obj = _paginate(request, queryset.order_by('-created_at'))

    return render(
        request,
        'adminpanel/users/list.html',
        {
            'active_nav': role_meta['nav'],
            'role': role,
            'role_meta': role_meta,
            'page_obj': page_obj,
            'q': query,
            'status_filter': status_filter,
        },
    )


@staff_required
def user_detail(request, pk):
    profile = get_object_or_404(
        UserProfile.objects.select_related('user'),
        pk=pk,
    )
    role_meta = ROLE_META.get(profile.role)
    if role_meta is None:
        raise Http404

    products = Product.objects.none()
    orders = Order.objects.none()
    if profile.role == UserProfile.ROLE_FARMER:
        products = (
            Product.objects.filter(farmer=profile)
            .select_related('farmer__user')
            .order_by('-created_at')[:10]
        )
        orders = (
            Order.objects.filter(product__farmer=profile)
            .select_related(
                'product',
                'product__farmer__user',
                'buyer__user',
            )
            .order_by('-created_at')[:10]
        )
    elif profile.role == UserProfile.ROLE_BUSINESS:
        orders = (
            Order.objects.filter(buyer=profile)
            .select_related(
                'product',
                'product__farmer__user',
                'buyer__user',
            )
            .order_by('-created_at')[:10]
        )

    submitted_reports = (
        ProfileReport.objects.filter(reporter=profile)
        .select_related('reported_user__user')
        .order_by('-created_at')[:5]
    )
    received_reports = (
        ProfileReport.objects.filter(reported_user=profile)
        .select_related('reporter__user')
        .order_by('-created_at')[:5]
    )

    context = {
        'active_nav': role_meta['nav'],
        'profile': profile,
        'role_meta': role_meta,
        'products': products,
        'orders': orders,
        'submitted_reports': submitted_reports,
        'received_reports': received_reports,
        'product_count': Product.objects.filter(farmer=profile).count(),
        'orders_placed_count': Order.objects.filter(buyer=profile).count(),
        'orders_received_count': Order.objects.filter(
            product__farmer=profile
        ).count(),
        'submitted_count': ProfileReport.objects.filter(
            reporter=profile
        ).count(),
        'received_count': ProfileReport.objects.filter(
            reported_user=profile
        ).count(),
    }
    return render(request, 'adminpanel/users/detail.html', context)


@staff_required
@require_POST
def user_toggle_active(request, pk):
    profile = get_object_or_404(
        UserProfile.objects.select_related('user'),
        pk=pk,
    )
    role_meta = ROLE_META.get(profile.role)
    if role_meta is None:
        raise Http404

    if profile.user_id == request.user.pk:
        messages.error(
            request,
            'You cannot change the status of your own account.',
        )
    else:
        profile.user.is_active = not profile.user.is_active
        profile.user.save(update_fields=['is_active'])
        state = 'activated' if profile.user.is_active else 'deactivated'
        messages.success(
            request,
            f'{profile.user.username} has been {state}.',
        )

    return redirect('adminpanel_user_detail', pk=profile.pk)


@staff_required
def report_list(request):
    queryset = ProfileReport.objects.select_related(
        'reporter__user',
        'reported_user__user',
    ).annotate(evidence_total=Count('evidence'))

    status_filter = request.GET.get('status', '').strip()
    if status_filter in ReportStatus.values:
        queryset = queryset.filter(status=status_filter)

    category_filter = request.GET.get('category', '').strip()
    if category_filter in ReportCategory.values:
        queryset = queryset.filter(category=category_filter)

    query = request.GET.get('q', '').strip()
    if query:
        queryset = queryset.filter(
            Q(reporter__user__username__icontains=query)
            | Q(reported_user__user__username__icontains=query)
            | Q(description__icontains=query)
        )

    page_obj = _paginate(request, queryset.order_by('-created_at'))

    return render(
        request,
        'adminpanel/reports/list.html',
        {
            'active_nav': 'reports',
            'page_obj': page_obj,
            'q': query,
            'status_filter': status_filter,
            'category_filter': category_filter,
            'status_choices': ReportStatus.choices,
            'category_choices': ReportCategory.choices,
        },
    )


@staff_required
def report_detail(request, pk):
    report = get_object_or_404(
        ProfileReport.objects.select_related(
            'reporter__user',
            'reported_user__user',
            'reviewed_by',
        ),
        pk=pk,
    )

    if request.method == 'POST':
        form = ReportReviewForm(request.POST, instance=report)
        if form.is_valid():
            report = form.save(commit=False)
            report.reviewed_by = request.user
            report.reviewed_at = timezone.now()
            report.save()
            messages.success(request, f'Report #{report.pk} updated.')
            return redirect('adminpanel_report_detail', pk=report.pk)
    else:
        form = ReportReviewForm(instance=report)

    return render(
        request,
        'adminpanel/reports/detail.html',
        {
            'active_nav': 'reports',
            'report': report,
            'form': form,
            'evidence_list': report.evidence.all(),
        },
    )


@staff_required
def report_evidence(request, pk):
    evidence = get_object_or_404(
        ReportEvidence.objects.select_related('report'),
        pk=pk,
    )

    try:
        file_handle = evidence.image.open('rb')
    except (OSError, ValueError) as exc:
        raise Http404('Evidence file not found.') from exc

    content_type, _ = mimetypes.guess_type(evidence.image.name or '')
    response = FileResponse(
        file_handle,
        content_type=content_type or 'application/octet-stream',
    )
    filename = (evidence.image.name or 'evidence').rsplit('/', 1)[-1]
    response['Content-Disposition'] = f'inline; filename="{filename}"'
    response['Cache-Control'] = 'private, no-store'
    response['X-Content-Type-Options'] = 'nosniff'
    return response


@staff_required
def product_list(request):
    queryset = Product.objects.select_related('farmer__user')

    query = request.GET.get('q', '').strip()
    if query:
        queryset = queryset.filter(
            Q(name__icontains=query)
            | Q(description__icontains=query)
            | Q(location__icontains=query)
            | Q(farmer__user__username__icontains=query)
        )

    category_filter = request.GET.get('category', '').strip()
    if category_filter in ProductCategory.values:
        queryset = queryset.filter(category=category_filter)

    status_filter = request.GET.get('status', '').strip()
    if status_filter == 'active':
        queryset = queryset.filter(is_active=True)
    elif status_filter == 'inactive':
        queryset = queryset.filter(is_active=False)

    page_obj = _paginate(request, queryset.order_by('-created_at'))

    return render(
        request,
        'adminpanel/products/list.html',
        {
            'active_nav': 'products',
            'page_obj': page_obj,
            'q': query,
            'category_filter': category_filter,
            'status_filter': status_filter,
            'category_choices': ProductCategory.choices,
        },
    )


@staff_required
def product_detail(request, pk):
    product = get_object_or_404(
        Product.objects.select_related('farmer__user'),
        pk=pk,
    )
    orders = (
        product.orders.select_related('buyer__user')
        .order_by('-created_at')[:10]
    )
    return render(
        request,
        'adminpanel/products/detail.html',
        {
            'active_nav': 'products',
            'product': product,
            'orders': orders,
        },
    )


@staff_required
@require_POST
def product_toggle_active(request, pk):
    product = get_object_or_404(Product, pk=pk)
    product.is_active = not product.is_active
    product.save(update_fields=['is_active', 'updated_at'])
    state = 'activated' if product.is_active else 'deactivated'
    messages.success(request, f'Product "{product.name}" has been {state}.')
    return redirect('adminpanel_product_detail', pk=product.pk)


@staff_required
def order_list(request):
    queryset = Order.objects.select_related(
        'product',
        'product__farmer__user',
        'buyer__user',
    )

    status_filter = request.GET.get('status', '').strip()
    if status_filter in OrderStatus.values:
        queryset = queryset.filter(status=status_filter)

    query = request.GET.get('q', '').strip()
    if query:
        filters = (
            Q(product__name__icontains=query)
            | Q(buyer__user__username__icontains=query)
            | Q(product__farmer__user__username__icontains=query)
        )
        if query.isdigit():
            filters |= Q(pk=int(query))
        queryset = queryset.filter(filters)

    page_obj = _paginate(request, queryset.order_by('-created_at'))

    return render(
        request,
        'adminpanel/orders/list.html',
        {
            'active_nav': 'orders',
            'page_obj': page_obj,
            'q': query,
            'status_filter': status_filter,
            'status_choices': OrderStatus.choices,
        },
    )


@staff_required
def order_detail(request, pk):
    order = get_object_or_404(
        Order.objects.select_related(
            'product',
            'product__farmer__user',
            'buyer__user',
        ),
        pk=pk,
    )
    return render(
        request,
        'adminpanel/orders/detail.html',
        {
            'active_nav': 'orders',
            'order': order,
        },
    )
