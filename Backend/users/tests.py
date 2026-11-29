from django.contrib.auth import get_user_model
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APITestCase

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
    }
    data.update(overrides)
    return data


class RegistrationTests(APITestCase):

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

    def test_login_rejects_wrong_password(self):
        response = self.client.post(
            reverse('login'),
            {'username': 'farmer1', 'password': 'WrongPass123!'},
            format='json',
        )

        self.assertEqual(response.status_code, status.HTTP_401_UNAUTHORIZED)


class ProfilePermissionTests(APITestCase):

    def setUp(self):
        self.client.post(
            reverse('farmer-register'), farmer_payload(), format='json'
        )
        self.client.post(
            reverse('business-register'), business_payload(), format='json'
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
        self.assertNotIn('company_name', farmer_response.data)

        self.authenticate(self.business_tokens)
        business_response = self.client.get(reverse('profile'))
        self.assertEqual(business_response.status_code, status.HTTP_200_OK)
        self.assertIn('company_name', business_response.data)
        self.assertNotIn('district', business_response.data)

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
