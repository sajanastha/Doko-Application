import shutil
import tempfile
from io import BytesIO
from pathlib import Path

from django.contrib.auth import get_user_model
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import override_settings
from django.urls import reverse
from PIL import Image
from rest_framework import status
from rest_framework.test import APITestCase

from api.models import UserProfile
from reports.models import ProfileReport, ReportEvidence

User = get_user_model()

PASSWORD = 'StrongPass123!'


def evidence_image(name='evidence.png', color='green'):
    buffer = BytesIO()
    Image.new('RGB', (12, 12), color=color).save(buffer, format='PNG')
    return SimpleUploadedFile(name, buffer.getvalue(), content_type='image/png')


class ReportApiTests(APITestCase):

    def setUp(self):
        super().setUp()
        self.temp_dir = tempfile.mkdtemp()
        self.media_override = override_settings(PRIVATE_MEDIA_ROOT=self.temp_dir)
        self.media_override.enable()
        self.addCleanup(self.media_override.disable)
        self.addCleanup(shutil.rmtree, self.temp_dir, True)

        self.reporter_user = User.objects.create_user(
            username='farmer1',
            email='farmer1@example.com',
            password=PASSWORD,
        )
        self.reporter = UserProfile.objects.create(
            user=self.reporter_user,
            role=UserProfile.ROLE_FARMER,
            full_name='Farmer One',
        )
        self.target_user = User.objects.create_user(
            username='business1',
            email='business1@example.com',
            password=PASSWORD,
        )
        self.target = UserProfile.objects.create(
            user=self.target_user,
            role=UserProfile.ROLE_BUSINESS,
            company_name='Target Traders',
        )

    def payload(self, **overrides):
        data = {
            'reported_user': self.target.pk,
            'category': 'scam_fraud',
            'description': 'This profile scammed several buyers in our district.',
        }
        data.update(overrides)
        return data

    def test_farmer_can_submit_report_with_multiple_evidence_images(self):
        self.client.force_authenticate(self.reporter_user)

        response = self.client.post(
            reverse('report-list-create'),
            {
                **self.payload(),
                'evidence': [
                    evidence_image('one.png', 'green'),
                    evidence_image('two.png', 'red'),
                ],
            },
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        report = ProfileReport.objects.get()
        self.assertEqual(report.reporter, self.reporter)
        self.assertEqual(report.reported_user, self.target)
        self.assertEqual(report.status, 'pending')
        self.assertEqual(report.evidence.count(), 2)
        for evidence in report.evidence.all():
            self.assertTrue(Path(evidence.image.path).is_file())
        self.assertTrue(Path(self.temp_dir).is_dir())

    def test_business_can_submit_report(self):
        self.client.force_authenticate(self.target_user)
        other_user = User.objects.create_user(
            username='farmer2',
            password=PASSWORD,
        )
        other = UserProfile.objects.create(
            user=other_user,
            role=UserProfile.ROLE_FARMER,
        )

        response = self.client.post(
            reverse('report-list-create'),
            {
                **self.payload(reported_user=other.pk),
                'evidence': [evidence_image()],
            },
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        self.assertEqual(ProfileReport.objects.count(), 1)

    def test_payment_issue_report_uses_existing_profile_report_record(self):
        self.client.force_authenticate(self.reporter_user)

        response = self.client.post(
            reverse('report-list-create'),
            {
                **self.payload(category='payment_issues'),
                'evidence': [evidence_image()],
            },
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        report = ProfileReport.objects.get()
        self.assertEqual(report.category, 'payment_issues')
        self.assertEqual(response.data['id'], report.pk)

    def test_report_cannot_target_own_profile(self):
        self.client.force_authenticate(self.reporter_user)

        response = self.client.post(
            reverse('report-list-create'),
            self.payload(reported_user=self.reporter.pk),
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('reported_user', response.data)
        self.assertFalse(ProfileReport.objects.exists())

    def test_report_target_must_be_farmer_or_business(self):
        admin_user = User.objects.create_user(
            username='notaprofile',
            password=PASSWORD,
        )
        odd_profile = UserProfile.objects.create(
            user=admin_user,
            role='support',
        )
        self.client.force_authenticate(self.reporter_user)

        response = self.client.post(
            reverse('report-list-create'),
            self.payload(reported_user=odd_profile.pk),
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('reported_user', response.data)
        self.assertFalse(ProfileReport.objects.exists())

    def test_evidence_image_is_required(self):
        self.client.force_authenticate(self.reporter_user)

        response = self.client.post(
            reverse('report-list-create'),
            self.payload(),
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('evidence', response.data)
        self.assertFalse(ProfileReport.objects.exists())

    def test_unauthenticated_user_cannot_submit_report(self):
        response = self.client.post(
            reverse('report-list-create'),
            self.payload(),
            format='multipart',
        )

        self.assertIn(
            response.status_code,
            (status.HTTP_401_UNAUTHORIZED, status.HTTP_403_FORBIDDEN),
        )
        self.assertFalse(ProfileReport.objects.exists())

    def test_staff_without_profile_cannot_submit_report(self):
        staff = User.objects.create_user(
            username='staff',
            password=PASSWORD,
            is_staff=True,
        )
        self.client.force_authenticate(staff)

        response = self.client.post(
            reverse('report-list-create'),
            self.payload(),
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
        self.assertFalse(ProfileReport.objects.exists())

    def test_list_only_returns_the_current_users_reports(self):
        other_user = User.objects.create_user(
            username='farmer2',
            password=PASSWORD,
        )
        other_profile = UserProfile.objects.create(
            user=other_user,
            role=UserProfile.ROLE_FARMER,
        )
        own_report = ProfileReport.objects.create(
            reporter=self.reporter,
            reported_user=self.target,
            category='spam',
            description='Repeated unsolicited advertising messages.',
        )
        ProfileReport.objects.create(
            reporter=other_profile,
            reported_user=self.target,
            category='spam',
            description='Another report that should not be listed.',
        )
        self.client.force_authenticate(self.reporter_user)

        response = self.client.get(reverse('report-list-create'))

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]['id'], own_report.pk)
        self.assertEqual(response.data[0]['evidence_count'], 0)

    def test_evidence_file_count_is_limited(self):
        self.client.force_authenticate(self.reporter_user)
        files = [
            evidence_image(f'image{i}.png')
            for i in range(6)
        ]

        response = self.client.post(
            reverse('report-list-create'),
            {**self.payload(), 'evidence': files},
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('evidence', response.data)
        self.assertFalse(ProfileReport.objects.exists())

    def test_invalid_evidence_extension_is_rejected(self):
        self.client.force_authenticate(self.reporter_user)
        bad_file = SimpleUploadedFile(
            'notes.txt',
            b'not an image',
            content_type='text/plain',
        )

        response = self.client.post(
            reverse('report-list-create'),
            {**self.payload(), 'evidence': [bad_file]},
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertFalse(ProfileReport.objects.exists())

    def test_oversized_evidence_is_rejected(self):
        self.client.force_authenticate(self.reporter_user)
        huge_file = SimpleUploadedFile(
            'huge.png',
            b'x' * (10 * 1024 * 1024 + 1),
            content_type='image/png',
        )

        response = self.client.post(
            reverse('report-list-create'),
            {**self.payload(), 'evidence': [huge_file]},
            format='multipart',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertFalse(ProfileReport.objects.exists())
        self.assertFalse(ReportEvidence.objects.exists())
