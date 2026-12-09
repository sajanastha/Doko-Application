from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APITestCase

from api.models import UserProfile
from .models import Conversation

User = get_user_model()


def create_user(username, role, **profile_fields):
    user = User.objects.create_user(
        username=username,
        email=f'{username}@example.com',
        password='StrongPass123!',
    )
    UserProfile.objects.create(
        user=user,
        role=role,
        full_name=f'{username.title()} Person',
        phone='+12025550100',
        address='1 Example Road',
        district='Central',
        **profile_fields,
    )
    return user


class ChatOtherParticipantProfileTests(APITestCase):
    def setUp(self):
        super().setUp()
        cache.clear()
        self.farmer = create_user(
            'profile-farmer',
            UserProfile.ROLE_FARMER,
            farm_name='Green Valley Farm',
            products_produced='Tomatoes',
        )
        self.business = create_user(
            'profile-business',
            UserProfile.ROLE_BUSINESS,
            company_name='Harvest House',
            business_type='Retail',
            company_address='Market Street',
        )
        self.outsider = create_user('profile-outsider', UserProfile.ROLE_FARMER)
        self.conversation = Conversation.objects.create(
            farmer=self.farmer.profile,
            business=self.business.profile,
        )
        self.url = reverse(
            'chat-other-participant-profile',
            args=[self.conversation.pk],
        )

    def test_business_participant_sees_other_farmers_profile(self):
        self.client.force_authenticate(self.business)

        response = self.client.get(self.url)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['id'], self.farmer.profile.pk)
        self.assertEqual(response.data['role'], UserProfile.ROLE_FARMER)
        self.assertEqual(response.data['farm_name'], 'Green Valley Farm')
        self.assertEqual(response.data['products_produced'], 'Tomatoes')
        self.assertEqual(response.data['phone'], '+12025550100')
        self.assertNotIn('email', response.data)

    def test_farmer_participant_sees_other_business_profile(self):
        self.client.force_authenticate(self.farmer)

        response = self.client.get(self.url)

        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data['id'], self.business.profile.pk)
        self.assertEqual(response.data['role'], UserProfile.ROLE_BUSINESS)
        self.assertEqual(response.data['company_name'], 'Harvest House')
        self.assertEqual(response.data['business_type'], 'Retail')
        self.assertNotIn('email', response.data)

    def test_non_participant_cannot_view_profile(self):
        self.client.force_authenticate(self.outsider)

        response = self.client.get(self.url)

        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)
