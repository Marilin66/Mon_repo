from django.http import FileResponse
from rest_framework import generics, status, filters
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from accounts.permissions import IsAdminGeneral
from .models import Resultat
from .permissions import IsResultatAccessible, IsResultatOwner
from .serializers import (
    ResultatSerializer, ResultatCreateSerializer,
    PartageSerializer, ResultatPublicSerializer,
)


# ──────────────────────────────────────────────
# Liste et dépôt de résultats
# ──────────────────────────────────────────────

class ResultatListCreateView(generics.ListCreateAPIView):
    """Liste des résultats / Dépôt par un laborantin."""

    filter_backends = [filters.SearchFilter, filters.OrderingFilter]
    search_fields = ['titre', 'patient__user__first_name', 'patient__user__last_name']
    ordering_fields = ['date_depot', 'date_analyse']

    def get_queryset(self):
        user = self.request.user
        queryset = Resultat.objects.select_related(
            'patient__user', 'laborantin', 'consultation'
        ).prefetch_related('partages__user')

        if user.role == 'patient':
            queryset = queryset.filter(patient__user=user)
        elif user.role == 'medecin':
            queryset = queryset.filter(partages__user=user)
        elif user.role == 'laborantin':
            queryset = queryset.filter(laborantin=user)
        elif user.role == 'admin_general':
            pass
        else:
            queryset = queryset.none()

        return queryset.distinct()

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return ResultatCreateSerializer
        return ResultatSerializer

    def get_permissions(self):
        if self.request.method == 'POST':
            # Seul un laborantin ou admin général peut déposer
            return [IsAuthenticated()]
        return [IsAuthenticated()]

    def perform_create(self, serializer):
        user = self.request.user
        if user.role not in ('laborantin', 'admin_general'):
            from rest_framework.exceptions import PermissionDenied
            raise PermissionDenied("Seul un laborantin peut déposer un résultat.")
        serializer.save()


# ──────────────────────────────────────────────
# Détail d'un résultat
# ──────────────────────────────────────────────

class ResultatDetailView(generics.RetrieveAPIView):
    """Détail d'un résultat (patient propriétaire ou médecin ayant accès)."""

    queryset = Resultat.objects.select_related(
        'patient__user', 'laborantin', 'consultation'
    ).prefetch_related('partages__user')
    serializer_class = ResultatSerializer
    permission_classes = [IsAuthenticated, IsResultatAccessible]


# ──────────────────────────────────────────────
# Téléchargement du fichier PDF
# ──────────────────────────────────────────────

class ResultatTelechargerView(APIView):
    """Télécharger le fichier PDF d'un résultat."""

    permission_classes = [IsAuthenticated, IsResultatAccessible]

    def get(self, request, pk):
        try:
            resultat = Resultat.objects.get(pk=pk)
        except Resultat.DoesNotExist:
            return Response({'error': 'Résultat introuvable.'}, status=status.HTTP_404_NOT_FOUND)

        # Vérifier les permissions d'objet
        self.check_object_permissions(request, resultat)

        if not resultat.fichier:
            return Response({'error': 'Aucun fichier associé.'}, status=status.HTTP_404_NOT_FOUND)

        return FileResponse(
            resultat.fichier.open('rb'),
            content_type='application/pdf',
            as_attachment=True,
            filename=f"{resultat.titre}.pdf",
        )


# ──────────────────────────────────────────────
# Partage avec un médecin
# ──────────────────────────────────────────────

class ResultatPartagerView(APIView):
    """Partager un résultat avec un médecin (patient propriétaire)."""

    permission_classes = [IsAuthenticated, IsResultatOwner]

    def post(self, request, pk):
        try:
            resultat = Resultat.objects.get(pk=pk)
        except Resultat.DoesNotExist:
            return Response({'error': 'Résultat introuvable.'}, status=status.HTTP_404_NOT_FOUND)

        self.check_object_permissions(request, resultat)

        serializer = PartageSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        medecin_id = serializer.validated_data['medecin']

        resultat.partages.add(medecin_id)

        # Notifier le médecin
        from accounts.models import Medecin
        from notifications.utils import create_notification
        medecin = Medecin.objects.select_related('user').get(pk=medecin_id)
        create_notification(
            user=medecin.user,
            type='nouveau_resultat',
            message=(
                f"{resultat.patient.user.get_full_name()} a partagé un résultat "
                f"d'analyse « {resultat.titre} » avec vous."
            ),
            lien=f"/api/resultats/{resultat.pk}/",
        )

        return Response({'message': 'Résultat partagé avec le médecin.'}, status=status.HTTP_200_OK)


class ResultatRetirerPartageView(APIView):
    """Retirer l'accès d'un médecin à un résultat (patient propriétaire)."""

    permission_classes = [IsAuthenticated, IsResultatOwner]

    def delete(self, request, pk, medecin_pk):
        try:
            resultat = Resultat.objects.get(pk=pk)
        except Resultat.DoesNotExist:
            return Response({'error': 'Résultat introuvable.'}, status=status.HTTP_404_NOT_FOUND)

        self.check_object_permissions(request, resultat)

        if not resultat.partages.filter(pk=medecin_pk).exists():
            return Response(
                {'error': "Ce médecin n'a pas accès à ce résultat."},
                status=status.HTTP_404_NOT_FOUND,
            )

        resultat.partages.remove(medecin_pk)

        return Response({'message': "Accès retiré."}, status=status.HTTP_200_OK)


# ──────────────────────────────────────────────
# Accès public via code
# ──────────────────────────────────────────────

class ResultatAccesCodeView(APIView):
    """Accéder à un résultat via son code d'accès (sans authentification)."""

    permission_classes = [AllowAny]

    def get(self, request, code):
        try:
            resultat = Resultat.objects.select_related('patient__user').get(code_acces=code)
        except Resultat.DoesNotExist:
            return Response(
                {'error': "Code d'accès invalide."},
                status=status.HTTP_404_NOT_FOUND,
            )

        serializer = ResultatPublicSerializer(resultat)
        return Response(serializer.data)
