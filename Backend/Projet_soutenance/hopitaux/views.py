from django.utils import timezone
from rest_framework import generics, status, filters
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.models import Medecin
from accounts.permissions import IsAdminGeneral, IsAdminGeneralOrAdminHopital
from notifications.utils import create_notification
from .models import Hopital, Service, HopitalService, MedecinService, DemandeAjoutService
from .permissions import IsAdminHopitalOwner
from .serializers import (
    HopitalListSerializer, HopitalCreateSerializer, HopitalUpdateSerializer,
    ServiceSerializer, HopitalServiceSerializer,
    MedecinServiceSerializer, MedecinServiceCreateSerializer,
    DemandeAjoutServiceSerializer, DemandeAjoutServiceCreateSerializer, DemandeRefusSerializer,
)


# ──────────────────────────────────────────────
# Hôpitaux
# ──────────────────────────────────────────────

class HopitalListCreateView(generics.ListCreateAPIView):
    """Liste publique des hôpitaux / Création par admin général."""

    filter_backends = [filters.SearchFilter]
    search_fields = ['nom', 'ville']

    def get_queryset(self):
        queryset = Hopital.objects.filter(is_active=True)
        ville = self.request.query_params.get('ville')
        if ville:
            queryset = queryset.filter(ville__icontains=ville)
        service_id = self.request.query_params.get('service')
        if service_id:
            queryset = queryset.filter(hopital_services__service_id=service_id)
        return queryset.distinct()

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return HopitalCreateSerializer
        return HopitalListSerializer

    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        return [IsAdminGeneral()]


class HopitalDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Détail, modification et désactivation d'un hôpital."""

    queryset = Hopital.objects.all()
    lookup_field = 'pk'

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            return HopitalUpdateSerializer
        return HopitalListSerializer

    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        if self.request.method == 'DELETE':
            return [IsAdminGeneral()]
        # PUT/PATCH : admin général ou admin de cet hôpital
        return [IsAdminGeneralOrAdminHopital(), IsAdminHopitalOwner()]

    def perform_destroy(self, instance):
        """Désactivation au lieu de suppression."""
        instance.is_active = False
        instance.save(update_fields=['is_active'])


# ──────────────────────────────────────────────
# Services globaux
# ──────────────────────────────────────────────

class ServiceListCreateView(generics.ListCreateAPIView):
    """Liste publique des services / Création par admin général."""

    serializer_class = ServiceSerializer

    def get_queryset(self):
        return Service.objects.filter(is_active=True)

    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        return [IsAdminGeneral()]


class ServiceDetailView(generics.RetrieveUpdateAPIView):
    """Détail et modification d'un service global."""

    queryset = Service.objects.all()
    serializer_class = ServiceSerializer

    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        return [IsAdminGeneral()]


# ──────────────────────────────────────────────
# Services d'un hôpital
# ──────────────────────────────────────────────

class HopitalServiceListView(generics.ListAPIView):
    """Liste des services proposés par un hôpital (public)."""

    serializer_class = HopitalServiceSerializer
    permission_classes = [AllowAny]

    def get_queryset(self):
        return HopitalService.objects.filter(
            hopital_id=self.kwargs['hopital_pk']
        ).select_related('service')


# ──────────────────────────────────────────────
# Demandes d'ajout de service
# ──────────────────────────────────────────────

class DemandeCreateView(generics.CreateAPIView):
    """Création d'une demande d'ajout de service (admin hôpital)."""

    serializer_class = DemandeAjoutServiceCreateSerializer
    permission_classes = [IsAdminGeneralOrAdminHopital]

    def perform_create(self, serializer):
        hopital_id = self.kwargs['hopital_pk']
        user = self.request.user

        # Vérifier que l'admin hôpital demande pour son propre hôpital
        if user.role == 'admin_hopital' and user.hopital_id != int(hopital_id):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Vous ne pouvez faire une demande que pour votre propre hôpital.")

        demande = serializer.save(hopital_id=hopital_id, demande_par=user)

        # Notifier tous les admins généraux
        from django.contrib.auth import get_user_model
        User = get_user_model()
        service_nom = (
            demande.service_existant.nom if demande.service_existant
            else demande.nom_nouveau_service
        )
        for admin in User.objects.filter(role='admin_general', is_active=True):
            create_notification(
                user=admin,
                type='demande_service',
                message=f"Nouvelle demande d'ajout du service « {service_nom} » pour l'hôpital {demande.hopital.nom}.",
                lien=f"/api/demandes/{demande.pk}/",
            )


class DemandeListView(generics.ListAPIView):
    """Liste des demandes (admin général = tout, admin hôpital = son hôpital)."""

    serializer_class = DemandeAjoutServiceSerializer
    permission_classes = [IsAdminGeneralOrAdminHopital]

    def get_queryset(self):
        user = self.request.user
        queryset = DemandeAjoutService.objects.select_related(
            'hopital', 'service_existant', 'demande_par', 'traite_par'
        )
        if user.role == 'admin_hopital':
            queryset = queryset.filter(hopital=user.hopital)
        return queryset


class DemandeValiderView(APIView):
    """Validation d'une demande d'ajout de service (admin général)."""

    permission_classes = [IsAdminGeneral]

    def post(self, request, pk):
        try:
            demande = DemandeAjoutService.objects.select_related(
                'hopital', 'service_existant', 'demande_par'
            ).get(pk=pk, statut='en_attente')
        except DemandeAjoutService.DoesNotExist:
            return Response(
                {'error': 'Demande introuvable ou déjà traitée.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        # Déterminer le service à associer
        if demande.service_existant:
            service = demande.service_existant
        else:
            # Créer le nouveau service global
            service = Service.objects.create(
                nom=demande.nom_nouveau_service,
                description=demande.description_nouveau_service,
            )

        # Associer le service à l'hôpital
        HopitalService.objects.get_or_create(hopital=demande.hopital, service=service)

        # Mettre à jour la demande
        demande.statut = 'valide'
        demande.date_traitement = timezone.now()
        demande.traite_par = request.user
        demande.save(update_fields=['statut', 'date_traitement', 'traite_par'])

        # Notifier l'admin hôpital
        create_notification(
            user=demande.demande_par,
            type='validation_service',
            message=f"Votre demande d'ajout du service « {service.nom} » pour l'hôpital {demande.hopital.nom} a été validée.",
        )

        return Response(
            {'message': f"Demande validée. Le service « {service.nom} » a été ajouté à l'hôpital."},
            status=status.HTTP_200_OK,
        )


class DemandeRefuserView(APIView):
    """Refus d'une demande d'ajout de service (admin général)."""

    permission_classes = [IsAdminGeneral]

    def post(self, request, pk):
        try:
            demande = DemandeAjoutService.objects.select_related(
                'hopital', 'service_existant', 'demande_par'
            ).get(pk=pk, statut='en_attente')
        except DemandeAjoutService.DoesNotExist:
            return Response(
                {'error': 'Demande introuvable ou déjà traitée.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        serializer = DemandeRefusSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        # Mettre à jour la demande
        demande.statut = 'refuse'
        demande.date_traitement = timezone.now()
        demande.traite_par = request.user
        demande.commentaire = serializer.validated_data.get('commentaire', '')
        demande.save(update_fields=['statut', 'date_traitement', 'traite_par', 'commentaire'])

        service_nom = (
            demande.service_existant.nom if demande.service_existant
            else demande.nom_nouveau_service
        )

        # Notifier l'admin hôpital
        message = f"Votre demande d'ajout du service « {service_nom} » pour l'hôpital {demande.hopital.nom} a été refusée."
        if demande.commentaire:
            message += f" Motif : {demande.commentaire}"

        create_notification(
            user=demande.demande_par,
            type='refus_service',
            message=message,
        )

        return Response(
            {'message': 'Demande refusée.'},
            status=status.HTTP_200_OK,
        )


# ──────────────────────────────────────────────
# Services d'un médecin
# ──────────────────────────────────────────────

class MedecinServiceListCreateView(APIView):
    """Liste et association des services d'un médecin."""

    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        return [IsAdminGeneralOrAdminHopital()]

    def get(self, request, medecin_pk):
        """Liste publique des services exercés par un médecin."""
        services = MedecinService.objects.filter(
            medecin_id=medecin_pk
        ).select_related('service')
        serializer = MedecinServiceSerializer(services, many=True)
        return Response(serializer.data)

    def post(self, request, medecin_pk):
        """Associer un service à un médecin."""
        try:
            medecin = Medecin.objects.select_related('user').get(pk=medecin_pk)
        except Medecin.DoesNotExist:
            return Response(
                {'error': 'Médecin introuvable.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        # Vérifier que l'admin hôpital gère ce médecin
        if request.user.role == 'admin_hopital' and medecin.user.hopital_id != request.user.hopital_id:
            return Response(
                {'error': "Vous ne pouvez gérer que les médecins de votre hôpital."},
                status=status.HTTP_403_FORBIDDEN,
            )

        serializer = MedecinServiceCreateSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        service_id = serializer.validated_data['service']

        # Vérifier que le service est proposé par l'hôpital du médecin
        if not HopitalService.objects.filter(
            hopital_id=medecin.user.hopital_id, service_id=service_id
        ).exists():
            return Response(
                {'error': "Ce service n'est pas proposé par l'hôpital du médecin."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        # Créer l'association
        obj, created = MedecinService.objects.get_or_create(
            medecin=medecin, service_id=service_id
        )

        if not created:
            return Response(
                {'message': "Ce service est déjà associé à ce médecin."},
                status=status.HTTP_200_OK,
            )

        return Response(
            MedecinServiceSerializer(obj).data,
            status=status.HTTP_201_CREATED,
        )


class MedecinServiceDeleteView(APIView):
    """Retirer un service d'un médecin."""

    permission_classes = [IsAdminGeneralOrAdminHopital]

    def delete(self, request, medecin_pk, service_pk):
        try:
            medecin = Medecin.objects.select_related('user').get(pk=medecin_pk)
        except Medecin.DoesNotExist:
            return Response(
                {'error': 'Médecin introuvable.'},
                status=status.HTTP_404_NOT_FOUND,
            )

        # Vérifier les permissions
        if request.user.role == 'admin_hopital' and medecin.user.hopital_id != request.user.hopital_id:
            return Response(
                {'error': "Vous ne pouvez gérer que les médecins de votre hôpital."},
                status=status.HTTP_403_FORBIDDEN,
            )

        deleted, _ = MedecinService.objects.filter(
            medecin=medecin, service_id=service_pk
        ).delete()

        if not deleted:
            return Response(
                {'error': "Association introuvable."},
                status=status.HTTP_404_NOT_FOUND,
            )

        return Response(status=status.HTTP_204_NO_CONTENT)
