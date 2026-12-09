
from rest_framework import generics
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny
from rest_framework.response import Response

from config.throttling import RegistrationRateThrottle
from .serializers import RegisterSerializer


@api_view(['GET'])
@permission_classes([AllowAny])
def api_root(request):
    return Response({'status': 'ok'})


class RegisterView(generics.CreateAPIView):

    serializer_class = RegisterSerializer
    permission_classes = [AllowAny]
    throttle_classes = [RegistrationRateThrottle]
