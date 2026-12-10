from io import BytesIO
import tempfile

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.files.uploadedfile import SimpleUploadedFile
from django.test import override_settings
from django.urls import reverse
from PIL import Image
from rest_framework import status
from rest_framework.test import APITestCase

from api.models import UserProfile

User = get_user_model()


def image_upload(filename):
    buffer = BytesIO()
    Image.new('RGB', (2, 2), color='green').save(buffer, format='PNG')
    return SimpleUploadedFile(
        filename,
        buffer.getvalue(),
        content_type='image/png',
    )


class AuthenticatedDashboardProfileTests(APITestCase):
    def setUp(self):
        super().setUp()
        cache.clear()
        self.farmer = User.objects.create_user(
            username='dashboard-farmer',
            email='farmer@example.com',
            password='StrongPass123!',
        )
        self.farmer_profile = UserProfile.objects.create(
            user=self.farmer,
            role=UserProfile.ROLE_FARMER,
            full_name='Asha Farmer',
            farm_name='Green Valley',
            district='Central',
        )
        self.business = User.objects.create_user(
            username='dashboard-business',
            email='business@example.com',
            password='StrongPass123!',
        )
        self.business_profile = UserProfile.objects.create(
            user=self.business,
            role=UserProfile.ROLE_BUSINESS,
            full_name='Ravi Buyer',
            company_name='Market House',
            business_type='Retail',
        )
        self.url = reverse('profile')

    def test_farmer_gets_own_role_profile_and_cover_image_field(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.get(self.url)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['id'], self.farmer_profile.pk)
        self.assertEqual(response.data['role'], UserProfile.ROLE_FARMER)
        self.assertEqual(response.data['farm_name'], 'Green Valley')
        self.assertIn('farmer_image', response.data)
        self.assertIn('cover_image', response.data)
        self.assertNotIn('company_name', response.data)

    def test_business_gets_own_role_profile(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(self.url)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['id'], self.business_profile.pk)
        self.assertEqual(response.data['role'], UserProfile.ROLE_BUSINESS)
        self.assertEqual(response.data['company_name'], 'Market House')
        self.assertIn('business_image', response.data)
        self.assertIn('cover_image', response.data)
        self.assertNotIn('farm_name', response.data)

    def test_patch_updates_only_authenticated_users_own_profile(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.patch(
            self.url,
            {'full_name': 'Asha Updated', 'farm_name': 'New Valley'},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        self.farmer_profile.refresh_from_db()
        self.business_profile.refresh_from_db()
        self.assertEqual(self.farmer_profile.full_name, 'Asha Updated')
        self.assertEqual(self.farmer_profile.farm_name, 'New Valley')
        self.assertEqual(self.business_profile.company_name, 'Market House')

    def test_farmer_can_upload_and_remove_profile_and_cover_images(self):
        self.client.force_authenticate(self.farmer)

        with tempfile.TemporaryDirectory() as media_root:
            with override_settings(MEDIA_ROOT=media_root):
                response = self.client.patch(
                    self.url,
                    {
                        'farmer_image': image_upload('farmer.png'),
                        'cover_image': image_upload('farm-cover.png'),
                    },
                    format='multipart',
                )

                self.assertEqual(
                    response.status_code, status.HTTP_200_OK, response.data
                )
                self.farmer_profile.refresh_from_db()
                self.assertTrue(self.farmer_profile.farmer_image.name)
                self.assertTrue(self.farmer_profile.cover_image.name)

                removed = self.client.patch(
                    self.url,
                    {'farmer_image': None, 'cover_image': None},
                    format='json',
                )

                self.assertEqual(
                    removed.status_code, status.HTTP_200_OK, removed.data
                )
                self.farmer_profile.refresh_from_db()
                self.assertFalse(self.farmer_profile.farmer_image)
                self.assertFalse(self.farmer_profile.cover_image)

    def test_business_can_upload_own_images_without_changing_farmer(self):
        self.client.force_authenticate(self.business)

        with tempfile.TemporaryDirectory() as media_root:
            with override_settings(MEDIA_ROOT=media_root):
                response = self.client.patch(
                    self.url,
                    {
                        'business_image': image_upload('business.png'),
                        'cover_image': image_upload('shop-cover.png'),
                    },
                    format='multipart',
                )

                self.assertEqual(
                    response.status_code, status.HTTP_200_OK, response.data
                )
                self.business_profile.refresh_from_db()
                self.farmer_profile.refresh_from_db()
                self.assertTrue(self.business_profile.business_image.name)
                self.assertTrue(self.business_profile.cover_image.name)
                self.assertFalse(self.farmer_profile.farmer_image)
                self.assertFalse(self.farmer_profile.cover_image)

    def test_unauthenticated_profile_access_is_rejected(self):
        response = self.client.get(self.url)
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)
