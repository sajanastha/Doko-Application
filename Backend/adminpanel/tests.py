import shutil
import tempfile
from io import BytesIO

from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import TestCase, override_settings
from django.urls import reverse
from PIL import Image

from api.models import UserProfile
from marketplace.models import Product
from orders.models import Order
from reports.models import ProfileReport, ReportEvidence

User = get_user_model()

PASSWORD = 'StrongPass123!'


def evidence_image(name='evidence.png', color='green'):
    buffer = BytesIO()
    Image.new('RGB', (12, 12), color=color).save(buffer, format='PNG')
    return SimpleUploadedFile(name, buffer.getvalue(), content_type='image/png')


class AdminDashboardTests(TestCase):

    def setUp(self):
        self.temp_dir = tempfile.mkdtemp()
        self.media_override = override_settings(PRIVATE_MEDIA_ROOT=self.temp_dir)
        self.media_override.enable()
        self.addCleanup(self.media_override.disable)
        self.addCleanup(shutil.rmtree, self.temp_dir, True)

        self.staff = User.objects.create_user(
            username='staff',
            email='staff@example.com',
            password=PASSWORD,
            is_staff=True,
        )
        self.farmer_user = User.objects.create_user(
            username='farmer1',
            email='farmer1@example.com',
            password=PASSWORD,
        )
        self.farmer = UserProfile.objects.create(
            user=self.farmer_user,
            role=UserProfile.ROLE_FARMER,
            full_name='Farmer One',
            phone='+1000000001',
            district='Northern',
        )
        self.business_user = User.objects.create_user(
            username='business1',
            email='business1@example.com',
            password=PASSWORD,
        )
        self.business = UserProfile.objects.create(
            user=self.business_user,
            role=UserProfile.ROLE_BUSINESS,
            company_name='Target Traders',
            phone='+1000000002',
        )
        self.product = Product.objects.create(
            farmer=self.farmer,
            name='Maize',
            category='maize',
            available_quantity=100,
            unit='kg',
            price_per_unit=10,
            location='Northern',
        )
        self.order = Order.objects.create(
            product=self.product,
            buyer=self.business,
            quantity=5,
            unit='kg',
            unit_price=10,
        )
        self.report = ProfileReport.objects.create(
            reporter=self.farmer,
            reported_user=self.business,
            category='scam_fraud',
            description='This profile scammed several buyers in our district.',
        )

    def protected_urls(self):
        return [
            reverse('adminpanel_dashboard'),
            reverse('adminpanel_farmers'),
            reverse('adminpanel_businesses'),
            reverse('adminpanel_reports'),
            reverse('adminpanel_products'),
            reverse('adminpanel_orders'),
            reverse('adminpanel_user_detail', args=[self.farmer.pk]),
            reverse('adminpanel_report_detail', args=[self.report.pk]),
            reverse('adminpanel_product_detail', args=[self.product.pk]),
            reverse('adminpanel_order_detail', args=[self.order.pk]),
        ]

    def test_login_page_is_public(self):
        response = self.client.get(reverse('adminpanel_login'))
        self.assertEqual(response.status_code, 200)
        self.assertContains(response, 'Staff sign in')

    def test_anonymous_users_are_redirected_to_login(self):
        for url in self.protected_urls():
            with self.subTest(url=url):
                response = self.client.get(url)
                self.assertEqual(response.status_code, 302)
                self.assertIn(reverse('adminpanel_login'), response['Location'])

    def test_regular_accounts_cannot_access_admin_pages(self):
        self.client.force_login(self.farmer_user)
        for url in self.protected_urls():
            with self.subTest(url=url):
                response = self.client.get(url)
                self.assertEqual(response.status_code, 403)

    def test_regular_accounts_cannot_use_admin_actions(self):
        self.client.force_login(self.business_user)

        toggle_response = self.client.post(
            reverse('adminpanel_user_toggle_active', args=[self.farmer.pk])
        )
        self.assertEqual(toggle_response.status_code, 403)
        self.farmer.user.refresh_from_db()
        self.assertTrue(self.farmer.user.is_active)

        review_response = self.client.post(
            reverse('adminpanel_report_detail', args=[self.report.pk]),
            {'status': 'resolved', 'admin_notes': 'Should not be allowed.'},
        )
        self.assertEqual(review_response.status_code, 403)
        self.report.refresh_from_db()
        self.assertEqual(self.report.status, 'pending')

    def test_staff_can_open_all_dashboard_pages(self):
        self.client.force_login(self.staff)
        for url in self.protected_urls():
            with self.subTest(url=url):
                response = self.client.get(url)
                self.assertEqual(response.status_code, 200)

    def test_non_staff_credentials_cannot_log_in(self):
        response = self.client.post(
            reverse('adminpanel_login'),
            {'username': 'farmer1', 'password': PASSWORD},
        )

        self.assertEqual(response.status_code, 200)
        self.assertContains(response, 'Only authorized DOKO staff accounts')
        self.assertNotIn('_auth_user_id', self.client.session)

    def test_staff_can_log_in_and_out(self):
        response = self.client.post(
            reverse('adminpanel_login'),
            {'username': 'staff', 'password': PASSWORD},
        )

        self.assertEqual(response.status_code, 302)
        self.assertEqual(response['Location'], reverse('adminpanel_dashboard'))
        self.assertIn('_auth_user_id', self.client.session)

        logout_response = self.client.post(reverse('adminpanel_logout'))

        self.assertEqual(logout_response.status_code, 302)
        self.assertEqual(logout_response['Location'], reverse('adminpanel_login'))
        self.assertNotIn('_auth_user_id', self.client.session)

    def test_staff_can_review_a_report(self):
        self.client.force_login(self.staff)

        response = self.client.post(
            reverse('adminpanel_report_detail', args=[self.report.pk]),
            {
                'status': 'under_review',
                'admin_notes': 'Checking the attached evidence.',
            },
        )

        self.assertEqual(response.status_code, 302)
        self.report.refresh_from_db()
        self.assertEqual(self.report.status, 'under_review')
        self.assertEqual(
            self.report.admin_notes,
            'Checking the attached evidence.',
        )
        self.assertEqual(self.report.reviewed_by, self.staff)
        self.assertIsNotNone(self.report.reviewed_at)

    def test_staff_can_toggle_user_account_status(self):
        self.client.force_login(self.staff)

        response = self.client.post(
            reverse('adminpanel_user_toggle_active', args=[self.farmer.pk])
        )
        self.assertEqual(response.status_code, 302)
        self.farmer.user.refresh_from_db()
        self.assertFalse(self.farmer.user.is_active)

        response = self.client.post(
            reverse('adminpanel_user_toggle_active', args=[self.farmer.pk])
        )
        self.assertEqual(response.status_code, 302)
        self.farmer.user.refresh_from_db()
        self.assertTrue(self.farmer.user.is_active)

    def test_staff_cannot_deactivate_their_own_account(self):
        self_staff = User.objects.create_user(
            username='selfstaff',
            password=PASSWORD,
            is_staff=True,
        )
        self_profile = UserProfile.objects.create(
            user=self_staff,
            role=UserProfile.ROLE_FARMER,
            full_name='Staff Member',
        )
        self.client.force_login(self_staff)

        response = self.client.post(
            reverse('adminpanel_user_toggle_active', args=[self_profile.pk])
        )

        self.assertEqual(response.status_code, 302)
        self_staff.refresh_from_db()
        self.assertTrue(self_staff.is_active)

    def test_staff_can_toggle_product_status(self):
        self.client.force_login(self.staff)

        response = self.client.post(
            reverse('adminpanel_product_toggle_active', args=[self.product.pk])
        )

        self.assertEqual(response.status_code, 302)
        self.product.refresh_from_db()
        self.assertFalse(self.product.is_active)

    def test_evidence_is_only_served_to_staff(self):
        evidence = ReportEvidence.objects.create(
            report=self.report,
            image=evidence_image(),
        )
        url = reverse('adminpanel_report_evidence', args=[evidence.pk])

        anonymous = self.client.get(url)
        self.assertEqual(anonymous.status_code, 302)
        self.assertIn(reverse('adminpanel_login'), anonymous['Location'])

        self.client.force_login(self.farmer_user)
        forbidden = self.client.get(url)
        self.assertEqual(forbidden.status_code, 403)
        self.client.logout()

        self.client.force_login(self.staff)
        response = self.client.get(url)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response['Content-Type'], 'image/png')
        self.assertEqual(response['Cache-Control'], 'private, no-store')
        self.assertTrue(b''.join(response.streaming_content))

    def test_evidence_has_no_public_url(self):
        evidence = ReportEvidence.objects.create(
            report=self.report,
            image=evidence_image(),
        )

        with self.assertRaises(ValueError):
            _ = evidence.image.url

    def test_existing_django_admin_still_loads(self):
        self.client.force_login(self.staff)
        response = self.client.get('/admin/')
        self.assertEqual(response.status_code, 200)
