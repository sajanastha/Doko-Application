import hashlib
import re
from datetime import timedelta
from unittest.mock import patch

from django.contrib.auth import get_user_model
from django.core import mail
from django.core.cache import cache
from django.urls import reverse
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APITestCase

from .models import PasswordResetToken

User = get_user_model()
REQUEST_URL = reverse('password-reset-request')
CONFIRM_URL = reverse('password-reset-confirm')
OLD_PASSWORD = 'OldStrongPass123!'
NEW_PASSWORD = 'NewStrongPass456!'


@patch.dict(
    'os.environ',
    {'DJANGO_EMAIL_BACKEND': 'django.core.mail.backends.locmem.EmailBackend'},
)
class PasswordResetTests(APITestCase):
    def setUp(self):
        super().setUp()
        cache.clear()
        if hasattr(mail, 'outbox'):
            mail.outbox.clear()
        self.user = User.objects.create_user(
            username='reset-user',
            email='reset@example.com',
            password=OLD_PASSWORD,
        )

    def request_reset(self, email='reset@example.com'):
        return self.client.post(REQUEST_URL, {'email': email}, format='json')

    def token_from_email(self):
        match = re.search(
            r'Your one-time reset code is:\s*([A-Za-z0-9_-]+)',
            mail.outbox[-1].body,
        )
        self.assertIsNotNone(match)
        return match.group(1)

    def confirm(self, token, password=NEW_PASSWORD):
        return self.client.post(
            CONFIRM_URL,
            {'token': token, 'new_password': password},
            format='json',
        )

    def test_known_and_unknown_emails_receive_identical_response(self):
        known = self.request_reset('RESET@example.com')
        unknown = self.request_reset('nobody@example.com')

        self.assertEqual(known.status_code, status.HTTP_202_ACCEPTED)
        self.assertEqual(unknown.status_code, status.HTTP_202_ACCEPTED)
        self.assertEqual(known.data, unknown.data)
        self.assertEqual(len(mail.outbox), 1)
        self.assertEqual(mail.outbox[0].to, ['reset@example.com'])

    def test_token_is_stored_as_digest_and_successfully_resets_password_once(self):
        self.request_reset()
        raw_token = self.token_from_email()
        saved = PasswordResetToken.objects.get(user=self.user)
        self.assertEqual(
            saved.token_digest,
            hashlib.sha256(raw_token.encode('utf-8')).hexdigest(),
        )
        self.assertNotEqual(saved.token_digest, raw_token)

        response = self.confirm(raw_token)

        self.assertEqual(response.status_code, status.HTTP_200_OK, response.data)
        self.user.refresh_from_db()
        self.assertTrue(self.user.check_password(NEW_PASSWORD))
        saved.refresh_from_db()
        self.assertIsNotNone(saved.used_at)
        replay = self.confirm(raw_token)
        self.assertEqual(replay.status_code, status.HTTP_400_BAD_REQUEST)

    def test_expired_token_is_rejected(self):
        raw_token = 'x' * 42
        PasswordResetToken.objects.create(
            user=self.user,
            token_digest=hashlib.sha256(raw_token.encode()).hexdigest(),
            expires_at=timezone.now() - timedelta(seconds=1),
        )

        response = self.confirm(raw_token)

        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.user.refresh_from_db()
        self.assertTrue(self.user.check_password(OLD_PASSWORD))

    def test_password_validators_run_before_token_is_consumed(self):
        self.request_reset()
        raw_token = self.token_from_email()

        weak = self.confirm(raw_token, 'short')

        self.assertEqual(weak.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertIn('new_password', weak.data)
        saved = PasswordResetToken.objects.get(user=self.user)
        self.assertIsNone(saved.used_at)
        self.assertEqual(self.confirm(raw_token).status_code, status.HTTP_200_OK)

    def test_reset_request_is_rate_limited_by_ip(self):
        for _ in range(3):
            self.assertEqual(self.request_reset().status_code, 202)

        response = self.request_reset('unknown@example.com')

        self.assertEqual(response.status_code, status.HTTP_429_TOO_MANY_REQUESTS)
