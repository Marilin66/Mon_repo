import logging

from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import ChatLog
from .serializers import ChatbotQuestionSerializer, ChatbotReponseSerializer
from .utils import appeler_chatbot

logger = logging.getLogger(__name__)


class ChatbotAskView(APIView):
    """Endpoint pour poser une question au chatbot médical."""

    permission_classes = [IsAuthenticated]

    def post(self, request):
        serializer = ChatbotQuestionSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        question = serializer.validated_data['question']

        try:
            reponse, modele = appeler_chatbot(question)
        except ValueError as e:
            return Response(
                {'error': str(e)},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
        except Exception as e:
            logger.error(f"Erreur chatbot : {e}")
            return Response(
                {'error': "Le service de chatbot est temporairement indisponible. Veuillez réessayer plus tard."},
                status=status.HTTP_503_SERVICE_UNAVAILABLE,
            )

        # Log anonyme (sans info utilisateur)
        ChatLog.objects.create(
            question=question,
            reponse=reponse,
            modele=modele,
        )

        return Response(
            ChatbotReponseSerializer({'question': question, 'reponse': reponse}).data,
            status=status.HTTP_200_OK,
        )
