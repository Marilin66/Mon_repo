from rest_framework import serializers

from accounts.models import Medecin, Patient
from .models import Resultat


class ResultatSerializer(serializers.ModelSerializer):
    """Serializer pour la lecture des résultats."""

    patient_nom = serializers.CharField(source='patient.user.get_full_name', read_only=True)
    laborantin_nom = serializers.CharField(source='laborantin.get_full_name', read_only=True, default=None)
    consultation_id = serializers.IntegerField(source='consultation.pk', read_only=True, default=None)
    medecins_partages = serializers.SerializerMethodField()

    class Meta:
        model = Resultat
        fields = [
            'id', 'patient', 'patient_nom', 'laborantin', 'laborantin_nom',
            'consultation', 'consultation_id', 'titre', 'fichier',
            'date_analyse', 'date_depot', 'code_acces', 'laboratoire',
            'medecins_partages',
        ]
        read_only_fields = ['id', 'date_depot', 'code_acces', 'laborantin']

    def get_medecins_partages(self, obj):
        return [
            {'id': m.pk, 'nom': m.user.get_full_name()}
            for m in obj.partages.select_related('user').all()
        ]


class ResultatCreateSerializer(serializers.ModelSerializer):
    """Serializer pour le dépôt d'un résultat par un laborantin."""

    patient = serializers.IntegerField(help_text="ID du patient")

    class Meta:
        model = Resultat
        fields = [
            'patient', 'consultation', 'titre', 'fichier',
            'date_analyse', 'laboratoire',
        ]

    def validate_patient(self, value):
        try:
            Patient.objects.get(pk=value, user__is_active=True)
        except Patient.DoesNotExist:
            raise serializers.ValidationError("Patient introuvable ou inactif.")
        return value

    def validate_fichier(self, value):
        if not value.name.lower().endswith('.pdf'):
            raise serializers.ValidationError("Seuls les fichiers PDF sont acceptés.")
        # Limite de taille : 10 Mo
        if value.size > 10 * 1024 * 1024:
            raise serializers.ValidationError("Le fichier ne doit pas dépasser 10 Mo.")
        return value

    def create(self, validated_data):
        patient_id = validated_data.pop('patient')
        user = self.context['request'].user

        resultat = Resultat.objects.create(
            patient_id=patient_id,
            laborantin=user,
            laboratoire=validated_data.get('laboratoire', '') or getattr(user, 'laborantin_profile', None) and user.laborantin_profile.laboratoire or '',
            **{k: v for k, v in validated_data.items() if k != 'laboratoire'},
        )

        # Notifier le patient
        from notifications.utils import create_notification
        create_notification(
            user=resultat.patient.user,
            type='nouveau_resultat',
            message=f"Un nouveau résultat d'analyse « {resultat.titre} » a été déposé.",
            lien=f"/api/resultats/{resultat.pk}/",
        )

        return resultat


class PartageSerializer(serializers.Serializer):
    """Serializer pour partager un résultat avec un médecin."""

    medecin = serializers.IntegerField()

    def validate_medecin(self, value):
        try:
            Medecin.objects.get(pk=value, statut='actif', user__is_active=True)
        except Medecin.DoesNotExist:
            raise serializers.ValidationError("Médecin introuvable ou inactif.")
        return value


class ResultatPublicSerializer(serializers.ModelSerializer):
    """Serializer pour l'accès public via code (informations limitées)."""

    patient_nom = serializers.CharField(source='patient.user.get_full_name', read_only=True)

    class Meta:
        model = Resultat
        fields = [
            'id', 'patient_nom', 'titre', 'fichier',
            'date_analyse', 'date_depot', 'laboratoire',
        ]
