from django.core.exceptions import ValidationError as DjangoValidationError
from django.db import transaction
from PIL import Image
from rest_framework import generics, status
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response

from users.permissions import IsFarmerOrBusiness

from .models import ProfileReport, ReportEvidence
from .serializers import ReportCreateSerializer, ReportSerializer
from .throttles import ReportCreateRateThrottle

MAX_EVIDENCE_FILES = 5


class ReportListCreateView(generics.ListCreateAPIView):
    """List the current user's reports or submit a new profile report."""

    permission_classes = [IsAuthenticated, IsFarmerOrBusiness]
    parser_classes = [MultiPartParser, FormParser, JSONParser]
    throttle_classes = [ReportCreateRateThrottle]

    def get_queryset(self):
        return (
            ProfileReport.objects.filter(reporter=self.request.user.profile)
            .select_related('reporter__user', 'reported_user__user')
            .prefetch_related('evidence')
        )

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return ReportCreateSerializer
        return ReportSerializer

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        files = request.FILES.getlist('evidence')
        if not files:
            return Response(
                {'evidence': ['At least one evidence image is required.']},
                status=status.HTTP_400_BAD_REQUEST,
            )
        if len(files) > MAX_EVIDENCE_FILES:
            return Response(
                {
                    'evidence': [
                        f'You can attach at most {MAX_EVIDENCE_FILES} images.'
                    ]
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        image_field = ReportEvidence._meta.get_field('image')
        evidence_errors = []
        for uploaded in files:
            try:
                image_field.run_validators(uploaded)
                with Image.open(uploaded) as image:
                    image.verify()
                uploaded.seek(0)
            except DjangoValidationError as exc:
                evidence_errors.extend(exc.messages)
            except (OSError, ValueError, SyntaxError, Image.DecompressionBombError):
                evidence_errors.append('Upload a valid image file.')

        if evidence_errors:
            return Response(
                {'evidence': evidence_errors},
                status=status.HTTP_400_BAD_REQUEST,
            )

        with transaction.atomic():
            report = serializer.save()
            for uploaded in files:
                ReportEvidence.objects.create(report=report, image=uploaded)

        output = ReportSerializer(report, context={'request': request})
        return Response(output.data, status=status.HTTP_201_CREATED)


__all__ = ['ReportListCreateView']
