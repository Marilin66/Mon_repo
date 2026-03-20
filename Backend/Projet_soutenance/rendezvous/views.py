from datetime import date, timedelta

from django.utils import timezone
from rest_framework import generics, status, filters
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.models import Medecin
from accounts.permissions import IsAdminGeneral, IsMedecin, IsPatient
from notifications.utils import create_notification
from .models import Disponibilite, RendezVous, Consultation
from .permissions import (
    IsDisponibiliteOwner, IsRendezVousMedecin, IsRendezVousParticipant,
    IsConsultationParticipant,
)
from .serializers import (
    DisponibiliteSerializer, DisponibiliteCreateSerializer, CreneauSerializer,
    RendezVousSerializer, RendezVousCreateSerializer, CommentaireSerializer,
    ConsultationSerializer, ConsultationUpdateSerializer,
)
from .utils import generer_creneaux


# ──────────────────────────────────────────────
# Disponibilités
# ──────────────────────────────────────────────

class DisponibiliteListCreateView(generics.ListCreateAPIView):
    """Liste et création des disponibilités."""

    filter_backends = [filters.OrderingFilter]
    ordering_fields = ['jour_semaine', 'heure_debut']

    def get_queryset(self):
        queryset = Disponibilite.objects.select_related('medecin__user')
        medecin_id = self.request.query_params.get('medecin')
        if medecin_id:
            queryset = queryset.filter(medecin_id=medecin_id)
        type_dispo = self.request.query_params.get('type')
        if type_dispo:
            queryset = queryset.filter(type=type_dispo)
        return queryset

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return DisponibiliteCreateSerializer
        return DisponibiliteSerializer

    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        return [IsMedecin() | IsAdminGeneral()]

    def perform_create(self, serializer):
        # Le médecin connecté est automatiquement le propriétaire
        if self.request.user.role == 'medecin':
            serializer.save(medecin=self.request.user.medecin_profile)
        else:
            # Admin général doit préciser le médecin
            serializer.save()


class DisponibiliteDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Détail, modification et suppression d'une disponibilité."""

    queryset = Disponibilite.objects.select_related('medecin__user')
    serializer_class = DisponibiliteSerializer
    permission_classes = [IsAuthenticated, IsDisponibiliteOwner]


class MedecinDisponibilitesView(generics.ListAPIView):
    """Plages d'un médecin spécifique (public)."""

    serializer_class = DisponibiliteSerializer
    permission_classes = [AllowAny]

    def get_queryset(self):
        return Disponibilite.objects.filter(
            medecin_id=self.kwargs['medecin_pk'],
            is_active=True,
        ).select_related('medecin__user')


class MedecinCreneauxView(APIView):
    """Créneaux libres d'un médecin sur une période (public)."""

    permission_classes = [AllowAny]

    def get(self, request, medecin_pk):
        try:
            medecin = Medecin.objects.get(pk=medecin_pk, statut='actif')
        except Medecin.DoesNotExist:
            return Response(
                {'error': 'Médecin introuvable ou inactif.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        # Paramètres de date (par défaut : 7 prochains jours)
        date_debut_str = request.query_params.get('date_debut')
        date_fin_str = request.query_params.get('date_fin')

        try:
            date_debut = date.fromisoformat(date_debut_str) if date_debut_str else date.today()
            date_fin = date.fromisoformat(date_fin_str) if date_fin_str else date_debut + timedelta(days=7)
        except ValueError:
            return Response(
                {'error': 'Format de date invalide. Utilisez AAAA-MM-JJ.'},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Limiter à 30 jours maximum
        if (date_fin - date_debut).days > 30:
            date_fin = date_debut + timedelta(days=30)

        creneaux = generer_creneaux(medecin, date_debut, date_fin)
        serializer = CreneauSerializer(creneaux, many=True)
        return Response(serializer.data)


# ──────────────────────────────────────────────
# Rendez-vous
# ──────────────────────────────────────────────

class RendezVousListCreateView(generics.ListCreateAPIView):
    """Liste des RDV de l'utilisateur connecté / Prise de RDV par un patient."""

    filter_backends = [filters.OrderingFilter]
    ordering_fields = ['date_heure', 'cree_le']

    def get_queryset(self):
        user = self.request.user
        queryset = RendezVous.objects.select_related(
            'patient__user', 'medecin__user'
        )

        if user.role == 'patient':
            queryset = queryset.filter(patient__user=user)
        elif user.role == 'medecin':
            queryset = queryset.filter(medecin__user=user)
        elif user.role == 'admin_general':
            pass  # Voit tout
        else:
            queryset = queryset.none()

        # Filtre par statut
        statut = self.request.query_params.get('statut')
        if statut:
            queryset = queryset.filter(statut=statut)

        return queryset

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return RendezVousCreateSerializer
        return RendezVousSerializer

    def get_permissions(self):
        if self.request.method == 'POST':
            return [IsPatient()]
        return [IsAuthenticated()]


class RendezVousDetailView(generics.RetrieveAPIView):
    """Détail d'un rendez-vous."""

    queryset = RendezVous.objects.select_related('patient__user', 'medecin__user')
    serializer_class = RendezVousSerializer
    permission_classes = [IsAuthenticated, IsRendezVousParticipant]


class RendezVousConfirmerView(APIView):
    """Confirmer un rendez-vous en attente (médecin)."""

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        try:
            rdv = RendezVous.objects.select_related('patient__user', 'medecin__user').get(
                pk=pk, medecin__user=request.user
            )
        except RendezVous.DoesNotExist:
            return Response({'error': 'Rendez-vous introuvable.'}, status=status.HTTP_404_NOT_FOUND)

        if rdv.statut != 'en_attente':
            return Response(
                {'error': f"Impossible de confirmer un rendez-vous avec le statut « {rdv.get_statut_display()} »."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        rdv.statut = 'confirme'
        rdv.save(update_fields=['statut', 'modifie_le'])

        create_notification(
            user=rdv.patient.user,
            type='rdv_confirme',
            message=(
                f"Votre rendez-vous avec Dr. {rdv.medecin.user.last_name} "
                f"le {rdv.date_heure.strftime('%d/%m/%Y à %H:%M')} a été confirmé."
            ),
            lien=f"/api/rendezvous/{rdv.pk}/",
        )

        return Response({'message': 'Rendez-vous confirmé.'}, status=status.HTTP_200_OK)


class RendezVousRefuserView(APIView):
    """Refuser un rendez-vous en attente (médecin)."""

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        try:
            rdv = RendezVous.objects.select_related('patient__user', 'medecin__user').get(
                pk=pk, medecin__user=request.user
            )
        except RendezVous.DoesNotExist:
            return Response({'error': 'Rendez-vous introuvable.'}, status=status.HTTP_404_NOT_FOUND)

        if rdv.statut != 'en_attente':
            return Response(
                {'error': f"Impossible de refuser un rendez-vous avec le statut « {rdv.get_statut_display()} »."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        serializer = CommentaireSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        rdv.statut = 'refuse'
        rdv.commentaire_annulation = serializer.validated_data['commentaire']
        rdv.save(update_fields=['statut', 'commentaire_annulation', 'modifie_le'])

        create_notification(
            user=rdv.patient.user,
            type='rdv_refuse',
            message=(
                f"Votre rendez-vous avec Dr. {rdv.medecin.user.last_name} "
                f"le {rdv.date_heure.strftime('%d/%m/%Y à %H:%M')} a été refusé. "
                f"Motif : {rdv.commentaire_annulation}"
            ),
            lien=f"/api/rendezvous/{rdv.pk}/",
        )

        return Response({'message': 'Rendez-vous refusé.'}, status=status.HTTP_200_OK)


class RendezVousAnnulerView(APIView):
    """Annuler un rendez-vous confirmé (médecin uniquement)."""

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        try:
            rdv = RendezVous.objects.select_related('patient__user', 'medecin__user').get(
                pk=pk, medecin__user=request.user
            )
        except RendezVous.DoesNotExist:
            return Response({'error': 'Rendez-vous introuvable.'}, status=status.HTTP_404_NOT_FOUND)

        if rdv.statut in ('annule', 'termine'):
            return Response(
                {'error': f"Impossible d'annuler un rendez-vous avec le statut « {rdv.get_statut_display()} »."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        serializer = CommentaireSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        rdv.statut = 'annule'
        rdv.commentaire_annulation = serializer.validated_data['commentaire']
        rdv.save(update_fields=['statut', 'commentaire_annulation', 'modifie_le'])

        create_notification(
            user=rdv.patient.user,
            type='rdv_annule',
            message=(
                f"Votre rendez-vous avec Dr. {rdv.medecin.user.last_name} "
                f"le {rdv.date_heure.strftime('%d/%m/%Y à %H:%M')} a été annulé. "
                f"Motif : {rdv.commentaire_annulation}"
            ),
            lien=f"/api/rendezvous/{rdv.pk}/",
        )

        return Response({'message': 'Rendez-vous annulé.'}, status=status.HTTP_200_OK)


class RendezVousTerminerView(APIView):
    """Marquer un rendez-vous comme terminé et créer la consultation (médecin)."""

    permission_classes = [IsAuthenticated]

    def post(self, request, pk):
        try:
            rdv = RendezVous.objects.select_related('patient__user', 'medecin__user').get(
                pk=pk, medecin__user=request.user
            )
        except RendezVous.DoesNotExist:
            return Response({'error': 'Rendez-vous introuvable.'}, status=status.HTTP_404_NOT_FOUND)

        if rdv.statut != 'confirme':
            return Response(
                {'error': "Seul un rendez-vous confirmé peut être marqué comme terminé."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Marquer comme terminé
        rdv.statut = 'termine'
        rdv.save(update_fields=['statut', 'modifie_le'])

        # Créer la consultation
        consultation = Consultation.objects.create(
            rendez_vous=rdv,
            compte_rendu=request.data.get('compte_rendu', ''),
            diagnostic=request.data.get('diagnostic', ''),
            prescription=request.data.get('prescription', ''),
        )

        create_notification(
            user=rdv.patient.user,
            type='consultation_ajoutee',
            message=(
                f"Votre consultation avec Dr. {rdv.medecin.user.last_name} "
                f"du {rdv.date_heure.strftime('%d/%m/%Y')} est terminée. "
                f"Le compte rendu est disponible."
            ),
            lien=f"/api/consultations/{consultation.pk}/",
        )

        return Response(
            ConsultationSerializer(consultation).data,
            status=status.HTTP_201_CREATED,
        )


# ──────────────────────────────────────────────
# Consultations
# ──────────────────────────────────────────────

class ConsultationListView(generics.ListAPIView):
    """Liste des consultations de l'utilisateur connecté."""

    serializer_class = ConsultationSerializer
    permission_classes = [IsAuthenticated]

    def get_queryset(self):
        user = self.request.user
        queryset = Consultation.objects.select_related(
            'rendez_vous__patient__user', 'rendez_vous__medecin__user'
        )

        if user.role == 'patient':
            queryset = queryset.filter(rendez_vous__patient__user=user)
        elif user.role == 'medecin':
            queryset = queryset.filter(rendez_vous__medecin__user=user)
        elif user.role == 'admin_general':
            pass
        else:
            queryset = queryset.none()

        return queryset


class ConsultationDetailView(generics.RetrieveUpdateAPIView):
    """Détail et mise à jour d'une consultation."""

    queryset = Consultation.objects.select_related(
        'rendez_vous__patient__user', 'rendez_vous__medecin__user'
    )
    permission_classes = [IsAuthenticated, IsConsultationParticipant]

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            # Seul le médecin peut modifier
            if self.request.user.role != 'medecin':
                from rest_framework.exceptions import PermissionDenied
                raise PermissionDenied("Seul le médecin peut modifier la consultation.")
            return ConsultationUpdateSerializer
        return ConsultationSerializer
