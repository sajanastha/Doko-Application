from django.conf import settings
from django.core.exceptions import ValidationError
from django.core.validators import FileExtensionValidator
from django.db import models
from django.db.models import Q

from api.models import UserProfile

from .storage import private_storage

EVIDENCE_IMAGE_MAX_BYTES = 10 * 1024 * 1024
EVIDENCE_IMAGE_EXTENSIONS = ['jpg', 'jpeg', 'png', 'webp']


def validate_evidence_image_size(image):
    if image.size > EVIDENCE_IMAGE_MAX_BYTES:
        raise ValidationError('Evidence images must be 10 MB or smaller.')


class ReportCategory(models.TextChoices):
    FAKE_PROFILE = 'fake_profile', 'Fake profile'
    SCAM_FRAUD = 'scam_fraud', 'Scam or fraud'
    PAYMENT_ISSUES = 'payment_issues', 'Payment issues'
    INAPPROPRIATE_CONTENT = 'inappropriate_content', 'Inappropriate content'
    HARASSMENT = 'harassment', 'Harassment'
    SPAM = 'spam', 'Spam'
    OTHER = 'other', 'Other'


class ReportStatus(models.TextChoices):
    PENDING = 'pending', 'Pending'
    UNDER_REVIEW = 'under_review', 'Under review'
    RESOLVED = 'resolved', 'Resolved'
    DISMISSED = 'dismissed', 'Dismissed'


class ProfileReport(models.Model):
    """A user-submitted report about a farmer or business profile."""

    reporter = models.ForeignKey(
        UserProfile,
        on_delete=models.CASCADE,
        related_name='reports_submitted',
    )
    reported_user = models.ForeignKey(
        UserProfile,
        on_delete=models.CASCADE,
        related_name='reports_received',
    )
    category = models.CharField(
        max_length=40,
        choices=ReportCategory.choices,
    )
    description = models.TextField()
    status = models.CharField(
        max_length=20,
        choices=ReportStatus.choices,
        default=ReportStatus.PENDING,
    )
    admin_notes = models.TextField(blank=True)
    reviewed_by = models.ForeignKey(
        settings.AUTH_USER_MODEL,
        null=True,
        blank=True,
        on_delete=models.SET_NULL,
        related_name='reports_reviewed',
    )
    reviewed_at = models.DateTimeField(null=True, blank=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        ordering = ['-created_at']
        indexes = [
            models.Index(
                fields=['status', '-created_at'],
                name='reports_status_created_idx',
            ),
            models.Index(
                fields=['reported_user', '-created_at'],
                name='reports_target_created_idx',
            ),
        ]
        constraints = [
            models.CheckConstraint(
                condition=~Q(reporter=models.F('reported_user_id')),
                name='reports_reporter_not_target',
            ),
        ]

    def __str__(self):
        return (
            f'Report #{self.pk} - {self.reporter.user.username} -> '
            f'{self.reported_user.user.username}'
        )

    @property
    def evidence_count(self):
        return self.evidence.count()


class ReportEvidence(models.Model):
    """An evidence image attached to a profile report.

    Files are stored outside MEDIA_ROOT and are only served through the
    staff-only admin dashboard view.
    """

    report = models.ForeignKey(
        ProfileReport,
        on_delete=models.CASCADE,
        related_name='evidence',
    )
    image = models.ImageField(
        storage=private_storage,
        upload_to='reports/evidence/%Y/%m/',
        validators=[
            FileExtensionValidator(EVIDENCE_IMAGE_EXTENSIONS),
            validate_evidence_image_size,
        ],
    )
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ['id']

    def __str__(self):
        return f'Evidence #{self.pk} for report #{self.report_id}'
