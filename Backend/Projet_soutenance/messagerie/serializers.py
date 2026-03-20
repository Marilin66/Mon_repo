from rest_framework import serializers

from rendezvous.models import Consultation
from .models import Message


class MessageSerializer(serializers.ModelSerializer):
    """Serializer pour la lecture des messages."""

    expediteur_nom = serializers.CharField(source='expediteur.get_full_name', read_only=True)
    destinataire_nom = serializers.CharField(source='destinataire.get_full_name', read_only=True)

    class Meta:
        model = Message
        fields = [
            'id', 'consultation', 'expediteur', 'expediteur_nom',
            'destinataire', 'destinataire_nom', 'contenu',
            'date_envoi', 'lu', 'piece_jointe',
        ]
        read_only_fields = [
            'id', 'expediteur', 'destinataire', 'date_envoi', 'lu',
        ]


class MessageCreateSerializer(serializers.Serializer):
    """Serializer pour l'envoi d'un message."""

    consultation = serializers.IntegerField()
    contenu = serializers.CharField()
    piece_jointe = serializers.FileField(required=False, allow_null=True)

    def validate_consultation(self, value):
        try:
            consultation = Consultation.objects.select_related(
                'rendez_vous__patient__user', 'rendez_vous__medecin__user'
            ).get(pk=value)
        except Consultation.DoesNotExist:
            raise serializers.ValidationError("Consultation introuvable.")

        rdv = consultation.rendez_vous
        if rdv.statut != 'termine':
            raise serializers.ValidationError("Le rendez-vous associé n'est pas terminé.")

        user = self.context['request'].user
        if user.pk not in (rdv.patient_id, rdv.medecin_id):
            raise serializers.ValidationError("Vous n'êtes pas participant de cette consultation.")

        self._consultation = consultation
        self._rdv = rdv
        return value

    def create(self, validated_data):
        user = self.context['request'].user
        rdv = self._rdv

        # Déterminer le destinataire automatiquement
        if user.pk == rdv.patient_id:
            destinataire = rdv.medecin.user
        else:
            destinataire = rdv.patient.user

        message = Message.objects.create(
            consultation=self._consultation,
            expediteur=user,
            destinataire=destinataire,
            contenu=validated_data['contenu'],
            piece_jointe=validated_data.get('piece_jointe'),
        )

        # Notifier le destinataire
        from notifications.utils import create_notification
        create_notification(
            user=destinataire,
            type='nouveau_message',
            message=f"Nouveau message de {user.get_full_name()} concernant votre consultation.",
            lien=f"/api/messages/?consultation={self._consultation.pk}",
        )

        return message


class ConversationSerializer(serializers.Serializer):
    """Serializer pour la liste des conversations (regroupées par consultation)."""

    consultation_id = serializers.IntegerField()
    patient_nom = serializers.CharField()
    medecin_nom = serializers.CharField()
    date_rdv = serializers.DateTimeField()
    dernier_message = serializers.CharField()
    date_dernier_message = serializers.DateTimeField()
    non_lus = serializers.IntegerField()
