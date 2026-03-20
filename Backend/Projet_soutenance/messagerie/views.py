from django.db.models import Q, Count, Max, Subquery, OuterRef
from rest_framework import generics, status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Message
from .permissions import IsConsultationParticipant, IsMessageDestinataire
from .serializers import (
    MessageSerializer, MessageCreateSerializer, ConversationSerializer,
)


class ConversationListView(APIView):
    """Liste des conversations de l'utilisateur connecté, regroupées par consultation."""

    permission_classes = [IsAuthenticated]

    def get(self, request):
        user = request.user

        # Trouver toutes les consultations où l'utilisateur a des messages
        messages = Message.objects.filter(
            Q(expediteur=user) | Q(destinataire=user)
        ).select_related(
            'consultation__rendez_vous__patient__user',
            'consultation__rendez_vous__medecin__user',
        )

        # Regrouper par consultation
        consultations_ids = messages.values_list('consultation_id', flat=True).distinct()

        conversations = []
        for consultation_id in consultations_ids:
            msgs = messages.filter(consultation_id=consultation_id)
            dernier = msgs.order_by('-date_envoi').first()
            non_lus = msgs.filter(destinataire=user, lu=False).count()

            rdv = dernier.consultation.rendez_vous
            conversations.append({
                'consultation_id': consultation_id,
                'patient_nom': rdv.patient.user.get_full_name(),
                'medecin_nom': rdv.medecin.user.get_full_name(),
                'date_rdv': rdv.date_heure,
                'dernier_message': dernier.contenu[:100],
                'date_dernier_message': dernier.date_envoi,
                'non_lus': non_lus,
            })

        # Trier par dernier message (le plus récent en premier)
        conversations.sort(key=lambda c: c['date_dernier_message'], reverse=True)

        serializer = ConversationSerializer(conversations, many=True)
        return Response(serializer.data)


class MessageListCreateView(generics.ListCreateAPIView):
    """Liste des messages d'une consultation / Envoi d'un message."""

    permission_classes = [IsAuthenticated, IsConsultationParticipant]

    def get_queryset(self):
        user = self.request.user
        queryset = Message.objects.select_related('expediteur', 'destinataire')

        consultation_id = self.request.query_params.get('consultation')
        if consultation_id:
            queryset = queryset.filter(consultation_id=consultation_id)
            # Marquer automatiquement comme lus les messages reçus par l'utilisateur
            queryset.filter(destinataire=user, lu=False).update(lu=True)
        else:
            queryset = queryset.filter(
                Q(expediteur=user) | Q(destinataire=user)
            )

        return queryset

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return MessageCreateSerializer
        return MessageSerializer


class MessageMarkReadView(APIView):
    """Marquer un message comme lu (destinataire uniquement)."""

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        try:
            message = Message.objects.get(pk=pk, destinataire=request.user)
        except Message.DoesNotExist:
            return Response(
                {'error': 'Message introuvable.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        message.lu = True
        message.save(update_fields=['lu'])

        return Response({'message': 'Message marqué comme lu.'}, status=status.HTTP_200_OK)
