from rest_framework.throttling import UserRateThrottle

from config.throttling import POSTOnlyThrottleMixin


class ReportCreateRateThrottle(POSTOnlyThrottleMixin, UserRateThrottle):
    """Limit report submissions per authenticated user."""

    scope = 'report_create'
