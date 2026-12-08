from io import BytesIO
import tempfile

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.core.files.uploadedfile import SimpleUploadedFile
from django.urls import reverse
from django.test import override_settings
from PIL import Image
from rest_framework import status
from rest_framework.test import APITestCase
from rest_framework_simplejwt.tokens import RefreshToken

from api.models import UserProfile

User = get_user_model()

PASSWORD = 'StrongPass123!'


def farmer_payload(**overrides):
    data = {
        'username': 'farmer1',
        'email': 'farmer1@example.com',
        'password': PASSWORD,
        'full_name': 'Kwame Farmer',
        'phone': '+1234567890',
        'address': '12 Farm Road',
        'district': 'Northern',
        'farm_name': 'Green Valley Farm',
        'products_produced': 'Tomatoes, spinach',
        'product_categories': 'Vegetables',
        'farmer_description': 'Family-run farm focused on fresh produce.',
    }
    data.update(overrides)
    return data


def business_payload(**overrides):
    data = {
        'username': 'business1',
        'email': 'business1@example.com',
        'password': PASSWORD,
        'full_name': 'Amina Business',
        'phone': '+1987654321',
        'company_name': 'Harvest Traders Ltd',
        'business_type': 'Grain exporter',
        'company_address': '45 Market Street',
        'contact_number': '+1987654321',
        'products_interested': 'Maize, honey',
        'business_description': 'Local grocery serving the neighborhood.',
    }
    data.update(overrides)
    return data


class RegistrationTests(APITestCase):

    def setUp(self):
        super().setUp()
        cache.clear()

    def test_farmer_registration_creates_hashed_user_and_profile(self):
        response = self.client.post(
            reverse('farmer-register'), farmer_payload(), format='json'
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)

        user = User.objects.get(username='farmer1')
        self.assertTrue(user.check_password(PASSWORD))
        self.assertNotEqual(user.password, PASSWORD)

        profile = UserProfile.objects.get(user=user)
        self.assertEqual(profile.role, UserProfile.ROLE_FARMER)
        self.assertEqual(profile.full_name, 'Kwame Farmer')
        self.assertEqual(profile.phone, '+1234567890')
        self.assertEqual(profile.address, '12 Farm Road')
        self.assertEqual(profile.district, 'Northern')
        self.assertEqual(profile.farm_name, 'Green Valley Farm')
        self.assertEqual(profile.products_produced, 'Tomatoes, spinach')
        self.assertEqual(profile.product_categories, 'Vegetables')
        self.assertEqual(
            profile.farmer_description,
            'Family-run farm focused on fresh produce.',
        )

        self.assertEqual(response.data['username'], 'farmer1')
        self.assertEqual(response.data['role'], 'farmer')
        self.assertIn('created_at', response.data)
        self.assertNotIn('password', response.data)

    def test_business_registration_creates_company_profile(self):
        response = self.client.post(
            reverse('business-register'), business_payload(), format='json'
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)

        profile = UserProfile.objects.get(user__username='business1')
        self.assertEqual(profile.role, UserProfile.ROLE_BUSINESS)
        self.assertEqual(profile.company_name, 'Harvest Traders Ltd')
        self.assertEqual(profile.business_type, 'Grain exporter')
        self.assertEqual(profile.company_address, '45 Market Street')
        self.assertEqual(profile.contact_number, '+1987654321')
        self.assertEqual(profile.products_interested, 'Maize, honey')
        self.assertEqual(
            profile.business_description,
            'Local grocery serving the neighborhood.',
        )

        self.assertNotIn('district', response.data)

    def test_role_cannot_be_overridden_by_payload(self):
        response = self.client.post(
            reverse('farmer-register'),
            farmer_payload(role='business'),
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        self.assertEqual(
            UserProfile.objects.get(user__username='farmer1').role,
            UserProfile.ROLE_FARMER,
        )

    def test_duplicate_username_is_rejected_case_insensitively(self):
        User.objects.create_user(
            username='Farmer1', email='other@example.com', password=PASSWORD
        )

        response = self.client.post(
            reverse('farmer-register'), farmer_payload(email='new@example.com')
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('username', response.data)

    def test_duplicate_email_is_rejected_case_insensitively(self):
        User.objects.create_user(
            username='other', email='Farmer1@Example.com', password=PASSWORD
        )

        response = self.client.post(
            reverse('farmer-register'),
            farmer_payload(username='another', email='farmer1@example.com'),
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('email', response.data)

    def test_weak_password_is_rejected(self):
        response = self.client.post(
            reverse('farmer-register'),
            farmer_payload(password='short'),
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('password', response.data)

    def test_invalid_phone_number_is_rejected(self):
        response = self.client.post(
            reverse('farmer-register'),
            farmer_payload(phone='not-a-number'),
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('phone', response.data)

    def test_farmer_registration_stores_optional_profile_image(self):
        image_buffer = BytesIO()
        Image.new('RGB', (2, 2), color='green').save(image_buffer, format='PNG')
        image_buffer.seek(0)
        upload = SimpleUploadedFile(
            'farm.png',
            image_buffer.read(),
            content_type='image/png',
        )

        with tempfile.TemporaryDirectory() as media_root:
            with override_settings(MEDIA_ROOT=media_root):
                response = self.client.post(
                    reverse('farmer-register'),
                    {**farmer_payload(), 'farmer_image': upload},
                    format='multipart',
                )

                self.assertEqual(
                    response.status_code, status.HTTP_201_CREATED, response.data
                )
                profile = UserProfile.objects.get(user__username='farmer1')
                self.assertTrue(profile.farmer_image.name.endswith('farm.png'))

    def test_missing_role_specific_fields_are_rejected(self):
        for url, field in [
            (reverse('farmer-register'), 'district'),
            (reverse('business-register'), 'company_name'),
        ]:
            with self.subTest(url=url, field=field):
                payload = (
                    farmer_payload() if 'farmer' in url else business_payload()
                )
                payload.pop(field)
                response = self.client.post(url, payload, format='json')

                self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
                self.assertIn(field, response.data)


class LoginTests(APITestCase):

    def setUp(self):
        super().setUp()
        cache.clear()
        self.client.post(
            reverse('farmer-register'), farmer_payload(), format='json'
        )

    def test_login_returns_access_and_refresh_tokens(self):
        response = self.client.post(
            reverse('login'),
            {'username': 'farmer1', 'password': PASSWORD},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        self.assertIn('access', response.data)
        self.assertIn('refresh', response.data)
        self.assertEqual(response.data['user']['role'], 'farmer')

        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {response.data['access']}"
        )
        profile_response = self.client.get(reverse('profile'))
        self.assertEqual(profile_response.status_code, status.HTTP_200_OK)

    def test_login_accepts_email_identifier(self):
        response = self.client.post(
            reverse('login'),
            {'email': 'FARMER1@example.com', 'password': PASSWORD},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        self.assertEqual(response.data['user']['username'], 'farmer1')

    def test_login_accepts_case_insensitive_username(self):
        response = self.client.post(
            reverse('login'),
            {'username': 'FARMER1', 'password': PASSWORD},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        self.assertIn('access', response.data)
        self.assertIn('refresh', response.data)
        self.assertEqual(response.data['user']['username'], 'farmer1')
        self.assertEqual(response.data['user']['role'], 'farmer')

        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {response.data['access']}"
        )
        profile_response = self.client.get(reverse('profile'))
        self.assertEqual(profile_response.status_code, status.HTTP_200_OK)

    def test_login_accepts_lowercase_identifier_for_mixed_case_username_with_profile(self):
        user = User.objects.create_user(
            username='MixedCaseFarmer',
            email='mixedcasefarmer@example.com',
            password=PASSWORD,
        )
        UserProfile.objects.create(
            user=user,
            role=UserProfile.ROLE_FARMER,
            full_name='Mixed Case Farmer',
            district='Northern',
        )

        response = self.client.post(
            reverse('login'),
            {'username': 'mixedcasefarmer', 'password': PASSWORD},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        self.assertEqual(response.data['user']['username'], 'MixedCaseFarmer')
        self.assertEqual(response.data['user']['role'], 'farmer')

        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {response.data['access']}"
        )
        profile_response = self.client.get(reverse('profile'))
        self.assertEqual(profile_response.status_code, status.HTTP_200_OK)
        self.assertEqual(profile_response.data['district'], 'Northern')
        self.assertEqual(UserProfile.objects.filter(user=user).count(), 1)

    def test_login_accepts_case_insensitive_username_for_legacy_user_without_profile(self):
        # Simulates legacy/manual accounts (e.g. Farmer2 id=5) that have no
        # UserProfile row. Login must still authenticate; no profile is created.
        user = User.objects.create_user(
            username='LegacyFarmer',
            email='legacyfarmer@example.com',
            password=PASSWORD,
        )
        self.assertFalse(UserProfile.objects.filter(user=user).exists())

        response = self.client.post(
            reverse('login'),
            {'username': 'legacyfarmer', 'password': PASSWORD},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        self.assertEqual(response.data['user']['username'], 'LegacyFarmer')
        self.assertIsNone(response.data['user']['role'])
        self.assertFalse(UserProfile.objects.filter(user=user).exists())

    def test_login_rejects_wrong_password(self):
        response = self.client.post(
            reverse('login'),
            {'username': 'farmer1', 'password': 'WrongPass123!'},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_login_rejects_unknown_username(self):
        response = self.client.post(
            reverse('login'),
            {'username': 'missinguser', 'password': PASSWORD},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class ProfileSetupTests(APITestCase):

    def setUp(self):
        super().setUp()
        cache.clear()
        self.user = User.objects.create_user(
            username='legacyuser',
            email='legacy@example.com',
            password=PASSWORD,
        )
        tokens = self.client.post(
            reverse('login'),
            {'username': 'legacyuser', 'password': PASSWORD},
            format='json',
        ).data
        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {tokens['access']}"
        )

    def test_setup_status_reports_unselected_role(self):
        response = self.client.get(reverse('profile-setup'))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIsNone(response.data['role'])
        self.assertEqual(response.data['username'], 'legacyuser')

    def test_user_can_create_one_selected_profile(self):
        response = self.client.post(
            reverse('profile-setup'),
            {
                'role': 'farmer',
                'full_name': 'Legacy Farmer',
                'phone': '+1234567890',
                'address': 'Farm Road',
                'district': 'West',
                'farm_name': 'Legacy Farm',
                'products_produced': 'Apples',
                'product_categories': 'Fruit',
                'farmer_description': 'Small orchard.',
            },
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_201_CREATED, response.data)
        self.assertEqual(response.data['role'], 'farmer')
        self.assertEqual(response.data['farm_name'], 'Legacy Farm')
        self.assertEqual(
            UserProfile.objects.filter(user=self.user).count(),
            1,
        )

        second_response = self.client.post(
            reverse('profile-setup'),
            {
                'role': 'business',
                'full_name': 'Legacy Farmer',
                'phone': '+1234567890',
                'company_name': 'Shop',
                'business_type': 'Shop',
                'company_address': 'Market Road',
                'contact_number': '+1234567890',
            },
            format='json',
        )
        self.assertEqual(
            second_response.status_code, status.HTTP_409_CONFLICT
        )
        self.assertEqual(
            UserProfile.objects.get(user=self.user).role,
            UserProfile.ROLE_FARMER,
        )

    def test_setup_requires_a_valid_role_and_role_fields(self):
        for payload in [
            {
                'full_name': 'Legacy User',
                'phone': '+1234567890',
            },
            {
                'role': 'other',
                'full_name': 'Legacy User',
                'phone': '+1234567890',
            },
            {
                'role': 'farmer',
                'full_name': 'Legacy User',
                'phone': 'invalid',
                'address': 'Farm Road',
                'district': 'West',
                'farm_name': 'Legacy Farm',
            },
        ]:
            with self.subTest(payload=payload):
                response = self.client.post(
                    reverse('profile-setup'), payload, format='json'
                )
                self.assertEqual(
                    response.status_code, status.HTTP_400_BAD_REQUEST
                )
        self.assertFalse(UserProfile.objects.filter(user=self.user).exists())

    def test_setup_requires_authentication(self):
        self.client.credentials()
        response = self.client.post(
            reverse('profile-setup'),
            {'role': 'farmer'},
            format='json',
        )
        self.assertEqual(
            response.status_code, status.HTTP_401_UNAUTHORIZED
        )


class ProfilePermissionTests(APITestCase):

    def setUp(self):
        super().setUp()
        cache.clear()
        self.client.post(
            reverse('farmer-register'), farmer_payload(username='farmer1'), format='json'
        )
        self.client.post(
            reverse('business-register'),
            business_payload(username='business1'),
            format='json',
        )

        self.farmer_tokens = self.client.post(
            reverse('login'),
            {'username': 'farmer1', 'password': PASSWORD},
            format='json',
        ).data
        self.business_tokens = self.client.post(
            reverse('login'),
            {'username': 'business1', 'password': PASSWORD},
            format='json',
        ).data

    def authenticate(self, tokens):
        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {tokens['access']}"
        )

    def test_farmer_can_read_and_update_farmer_profile(self):
        self.authenticate(self.farmer_tokens)

        response = self.client.get(reverse('farmer-profile'))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['district'], 'Northern')
        self.assertNotIn('company_name', response.data)

        update = self.client.patch(
            reverse('farmer-profile'),
            {'district': 'Western', 'phone': '+1112223333'},
            format='json',
        )
        self.assertEqual(update.status_code, status.HTTP_200_OK, update.data)

        profile = UserProfile.objects.get(user__username='farmer1')
        self.assertEqual(profile.district, 'Western')
        self.assertEqual(profile.phone, '+1112223333')

    def test_business_can_read_and_update_business_profile(self):
        self.authenticate(self.business_tokens)

        response = self.client.get(reverse('business-profile'))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['company_name'], 'Harvest Traders Ltd')
        self.assertNotIn('district', response.data)

        update = self.client.patch(
            reverse('business-profile'),
            {'company_name': 'New Harvest Traders Ltd'},
            format='json',
        )
        self.assertEqual(update.status_code, status.HTTP_200_OK, update.data)
        self.assertEqual(
            UserProfile.objects.get(user__username='business1').company_name,
            'New Harvest Traders Ltd',
        )

    def test_generic_profile_endpoint_uses_stored_role(self):
        self.authenticate(self.farmer_tokens)
        farmer_response = self.client.get(reverse('profile'))
        self.assertEqual(farmer_response.status_code, status.HTTP_200_OK)
        self.assertIn('district', farmer_response.data)
        self.assertEqual(farmer_response.data['farm_name'], 'Green Valley Farm')
        self.assertEqual(
            farmer_response.data['products_produced'], 'Tomatoes, spinach'
        )
        self.assertNotIn('company_name', farmer_response.data)

        self.authenticate(self.business_tokens)
        business_response = self.client.get(reverse('profile'))
        self.assertEqual(business_response.status_code, status.HTTP_200_OK)
        self.assertIn('company_name', business_response.data)
        self.assertEqual(
            business_response.data['products_interested'], 'Maize, honey'
        )
        self.assertNotIn('district', business_response.data)

    def test_profile_updates_save_role_specific_details_on_own_profile(self):
        self.authenticate(self.farmer_tokens)
        farmer_update = self.client.patch(
            reverse('profile'),
            {
                'farm_name': 'New Farm',
                'products_produced': 'Apples',
                'product_categories': 'Fruit',
                'farmer_description': 'Organic orchard.',
            },
            format='json',
        )
        self.assertEqual(
            farmer_update.status_code, status.HTTP_200_OK, farmer_update.data
        )
        self.assertEqual(farmer_update.data['farm_name'], 'New Farm')
        self.assertEqual(
            UserProfile.objects.get(user__username='farmer1').farmer_description,
            'Organic orchard.',
        )

        self.authenticate(self.business_tokens)
        business_update = self.client.patch(
            reverse('profile'),
            {
                'products_interested': 'Tea',
                'business_description': 'Restaurant sourcing local produce.',
            },
            format='json',
        )
        self.assertEqual(
            business_update.status_code, status.HTTP_200_OK, business_update.data
        )
        self.assertEqual(business_update.data['products_interested'], 'Tea')
        self.assertEqual(
            UserProfile.objects.get(
                user__username='business1'
            ).business_description,
            'Restaurant sourcing local produce.',
        )

    def test_cross_role_access_is_forbidden(self):
        self.authenticate(self.business_tokens)
        self.assertEqual(
            self.client.get(reverse('farmer-profile')).status_code,
            status.HTTP_403_FORBIDDEN,
        )

        self.authenticate(self.farmer_tokens)
        self.assertEqual(
            self.client.get(reverse('business-profile')).status_code,
            status.HTTP_403_FORBIDDEN,
        )

    def test_profile_requires_authentication(self):
        self.client.credentials()
        response = self.client.get(reverse('profile'))
        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_admin_profile_list_is_admin_only(self):
        self.authenticate(self.farmer_tokens)
        self.assertEqual(
            self.client.get(reverse('admin-profiles')).status_code,
            status.HTTP_403_FORBIDDEN,
        )

        User.objects.create_superuser(
            'admin', 'admin@example.com', 'AdminPass123!'
        )
        admin_tokens = self.client.post(
            reverse('login'),
            {'username': 'admin', 'password': 'AdminPass123!'},
            format='json',
        ).data
        self.authenticate(admin_tokens)

        response = self.client.get(reverse('admin-profiles'))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(len(response.data), 2)


class LogoutTests(APITestCase):

    def setUp(self):
        super().setUp()
        cache.clear()

    def test_logout_blacklists_refresh_token(self):
        self.client.post(
            reverse('farmer-register'), farmer_payload(), format='json'
        )
        tokens = self.client.post(
            reverse('login'),
            {'username': 'farmer1', 'password': PASSWORD},
            format='json',
        ).data

        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {tokens['access']}"
        )
        logout = self.client.post(
            reverse('logout'), {'refresh': tokens['refresh']}, format='json'
        )
        self.assertEqual(logout.status_code, status.HTTP_205_RESET_CONTENT)

        self.client.credentials()
        refreshed = self.client.post(
            reverse('token-refresh'), {'refresh': tokens['refresh']}, format='json'
        )
        self.assertEqual(refreshed.status_code, status.HTTP_401_UNAUTHORIZED)

    def test_logout_requires_refresh_token(self):
        self.client.post(
            reverse('farmer-register'), farmer_payload(), format='json'
        )
        tokens = self.client.post(
            reverse('login'),
            {'username': 'farmer1', 'password': PASSWORD},
            format='json',
        ).data
        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {tokens['access']}"
        )

        response = self.client.post(reverse('logout'), {}, format='json')
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class ThrottlingTests(APITestCase):

    def setUp(self):
        super().setUp()
        cache.clear()

    def test_login_is_limited_to_five_requests_per_minute_per_ip(self):
        User.objects.create_user(
            username='throttleuser',
            email='throttleuser@example.com',
            password=PASSWORD,
        )
        payload = {'username': 'throttleuser', 'password': PASSWORD}

        for _ in range(5):
            response = self.client.post(reverse('login'), payload, format='json')
            self.assertEqual(
                response.status_code, status.HTTP_200_OK, response.data
            )

        response = self.client.post(reverse('login'), payload, format='json')
        self.assertEqual(response.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

    def test_token_refresh_is_limited_to_ten_requests_per_minute_per_ip(self):
        payload = {'refresh': 'invalid-refresh-token'}

        for _ in range(10):
            response = self.client.post(
                reverse('token-refresh'), payload, format='json'
            )
            self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)

        response = self.client.post(
            reverse('token-refresh'), payload, format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

    def test_registration_endpoints_share_three_per_hour_per_ip_limit(self):
        responses = [
            self.client.post(
                reverse('farmer-register'),
                farmer_payload(
                    username='shared1', email='shared1@example.com'
                ),
                format='json',
            ),
            self.client.post(
                reverse('business-register'),
                business_payload(
                    username='shared2', email='shared2@example.com'
                ),
                format='json',
            ),
            self.client.post(
                reverse('register'),
                {
                    'username': 'shared3',
                    'email': 'shared3@example.com',
                    'password': PASSWORD,
                    'role': 'farmer',
                },
                format='json',
            ),
        ]

        for response in responses:
            self.assertEqual(
                response.status_code, status.HTTP_201_CREATED, response.data
            )

        response = self.client.post(
            reverse('farmer-register'),
            farmer_payload(username='shared4', email='shared4@example.com'),
            format='json',
        )
        self.assertEqual(response.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

    def test_logout_is_limited_to_ten_requests_per_minute_per_user(self):
        user = User.objects.create_user(
            username='logoutuser', password=PASSWORD
        )

        for _ in range(10):
            refresh = RefreshToken.for_user(user)
            self.client.credentials(
                HTTP_AUTHORIZATION=f"Bearer {refresh.access_token}"
            )
            response = self.client.post(
                reverse('logout'), {'refresh': str(refresh)}, format='json'
            )
            self.assertEqual(
                response.status_code,
                status.HTTP_205_RESET_CONTENT,
                response.data,
            )

        refresh = RefreshToken.for_user(user)
        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {refresh.access_token}"
        )
        response = self.client.post(
            reverse('logout'), {'refresh': str(refresh)}, format='json'
        )
        self.assertEqual(response.status_code, status.HTTP_429_TOO_MANY_REQUESTS)

        other_user = User.objects.create_user(
            username='otherlogoutuser', password=PASSWORD
        )
        other_refresh = RefreshToken.for_user(other_user)
        self.client.credentials(
            HTTP_AUTHORIZATION=f"Bearer {other_refresh.access_token}"
        )
        response = self.client.post(
            reverse('logout'), {'refresh': str(other_refresh)}, format='json'
        )
        self.assertEqual(
            response.status_code, status.HTTP_205_RESET_CONTENT, response.data
        )
