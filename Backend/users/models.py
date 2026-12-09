from django.db import models
from django.conf import settings


class PasswordResetToken(models.Model):
    """Persist only a digest of each short-lived, single-use reset code."""

    user = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        related_name='password_reset_tokens',
        on_delete=models.CASCADE,
    )
    token_digest = models.CharField(max_length=64, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()
    used_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        indexes = [
            models.Index(
                fields=['user', 'used_at'],
                name='users_reset_user_used_idx',
            )
        ]

    def __str__(self):
        return f'Password reset token for user {self.user_id}'
