import csv
import io

from django.contrib.auth import get_user_model
from django.core.cache import cache
from django.http import HttpResponse
from django.utils.crypto import get_random_string
from rest_framework import generics, status, filters
from rest_framework.parsers import MultiPartParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from .models import Patient, Medecin, Laborantin
from .permissions import IsAdminGeneral, IsAdminGeneralOrAdminHopital
from .serializers import (
    PatientRegisterSerializer, UserMeSerializer,
    MedecinCreateSerializer, MedecinListSerializer, MedecinUpdateSerializer,
    LaborantinCreateSerializer, LaborantinListSerializer, LaborantinUpdateSerializer,
    PatientListSerializer, PatientUpdateSerializer,
    AdminHopitalCreateSerializer, AdminHopitalListSerializer, AdminHopitalUpdateSerializer,
    MedecinCSVImportSerializer,
)
from .utils import generate_email_verification_token, send_verification_email, send_account_created_email

User = get_user_model()


# ──────────────────────────────────────────────
# Inscription et vérification email
# ──────────────────────────────────────────────

class PatientRegisterView(generics.CreateAPIView):
    """Inscription d'un nouveau patient."""

    serializer_class = PatientRegisterSerializer
    permission_classes = [AllowAny]

    def create(self, request, *args, **kwargs):
        serializer = self.get_serializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        user = serializer.save()

        # Générer et stocker le token de vérification (valide 24h)
        token = generate_email_verification_token()
        cache.set(f'email_verification_{token}', user.pk, timeout=86400)

        # Envoyer l'email de vérification
        send_verification_email(user, token)

        return Response(
            {'message': "Inscription réussie. Un email de confirmation a été envoyé à votre adresse."},
            status=status.HTTP_201_CREATED,
        )


class VerifyEmailView(APIView):
    """Vérification de l'adresse email du patient."""

    permission_classes = [AllowAny]

    def get(self, request, token):
        user_pk = cache.get(f'email_verification_{token}')

        if user_pk is None:
            return Response(
                {'error': "Le lien de vérification est invalide ou a expiré."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            user = User.objects.get(pk=user_pk)
        except User.DoesNotExist:
            return Response(
                {'error': "Utilisateur introuvable."},
                status=status.HTTP_404_NOT_FOUND,
            )

        user.is_active = True
        user.is_email_verified = True
        user.save(update_fields=['is_active', 'is_email_verified'])

        # Supprimer le token utilisé
        cache.delete(f'email_verification_{token}')

        # Créer une notification de bienvenue
        from notifications.utils import create_notification
        create_notification(
            user=user,
            type='compte_cree',
            message=f"Bienvenue {user.first_name} ! Votre compte a été activé avec succès.",
        )

        return Response(
            {'message': "Votre email a été vérifié avec succès. Votre compte est maintenant actif."},
            status=status.HTTP_200_OK,
        )


# ──────────────────────────────────────────────
# Profil utilisateur connecté
# ──────────────────────────────────────────────

class UserMeView(generics.RetrieveUpdateAPIView):
    """Récupération et mise à jour du profil de l'utilisateur connecté."""

    serializer_class = UserMeSerializer
    permission_classes = [IsAuthenticated]

    def get_object(self):
        return self.request.user


# ──────────────────────────────────────────────
# Gestion des médecins
# ──────────────────────────────────────────────

class MedecinListCreateView(generics.ListCreateAPIView):
    """Liste publique des médecins actifs / Création par admin."""

    filter_backends = [filters.SearchFilter]
    search_fields = ['user__first_name', 'user__last_name', 'numero_ordre']

    def get_queryset(self):
        queryset = Medecin.objects.select_related('user', 'user__hopital').filter(
            user__is_active=True, statut='actif'
        )
        hopital_id = self.request.query_params.get('hopital')
        if hopital_id:
            queryset = queryset.filter(user__hopital_id=hopital_id)
        return queryset

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return MedecinCreateSerializer
        return MedecinListSerializer

    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        return [IsAdminGeneralOrAdminHopital()]

    def perform_create(self, serializer):
        medecin = serializer.save()
        from notifications.utils import create_notification
        create_notification(
            user=medecin.user,
            type='compte_cree',
            message=f"Bienvenue Dr. {medecin.user.last_name} ! Votre compte médecin a été créé.",
        )


class MedecinDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Détail, modification et désactivation d'un médecin."""

    queryset = Medecin.objects.select_related('user', 'user__hopital')
    lookup_field = 'pk'

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            return MedecinUpdateSerializer
        return MedecinListSerializer

    def get_permissions(self):
        if self.request.method == 'GET':
            return [AllowAny()]
        return [IsAdminGeneralOrAdminHopital()]

    def check_object_permissions(self, request, obj):
        super().check_object_permissions(request, obj)
        # L'admin hôpital ne peut modifier que les médecins de son hôpital
        if request.method in ('PUT', 'PATCH', 'DELETE'):
            if request.user.role == 'admin_hopital' and obj.user.hopital_id != request.user.hopital_id:
                self.permission_denied(request, message="Vous ne pouvez gérer que les médecins de votre hôpital.")

    def perform_destroy(self, instance):
        """Désactivation au lieu de suppression."""
        instance.user.is_active = False
        instance.user.save(update_fields=['is_active'])
        instance.statut = 'inactif'
        instance.save(update_fields=['statut'])


# ──────────────────────────────────────────────
# Gestion des laborantins
# ──────────────────────────────────────────────

class LaborantinListCreateView(generics.ListCreateAPIView):
    """Liste et création des laborantins."""

    filter_backends = [filters.SearchFilter]
    search_fields = ['user__first_name', 'user__last_name']

    def get_queryset(self):
        queryset = Laborantin.objects.select_related('user', 'user__hopital').filter(user__is_active=True)
        hopital_id = self.request.query_params.get('hopital')
        if hopital_id:
            queryset = queryset.filter(user__hopital_id=hopital_id)

        # L'admin hôpital ne voit que les laborantins de son hôpital
        if self.request.user.is_authenticated and self.request.user.role == 'admin_hopital':
            queryset = queryset.filter(user__hopital_id=self.request.user.hopital_id)

        return queryset

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return LaborantinCreateSerializer
        return LaborantinListSerializer

    def get_permissions(self):
        if self.request.method == 'GET':
            return [IsAdminGeneralOrAdminHopital()]
        return [IsAdminGeneralOrAdminHopital()]

    def perform_create(self, serializer):
        laborantin = serializer.save()
        from notifications.utils import create_notification
        create_notification(
            user=laborantin.user,
            type='compte_cree',
            message=f"Bienvenue {laborantin.user.first_name} ! Votre compte laborantin a été créé.",
        )


class LaborantinDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Détail, modification et désactivation d'un laborantin."""

    queryset = Laborantin.objects.select_related('user', 'user__hopital')
    lookup_field = 'pk'

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            return LaborantinUpdateSerializer
        return LaborantinListSerializer

    def get_permissions(self):
        return [IsAdminGeneralOrAdminHopital()]

    def check_object_permissions(self, request, obj):
        super().check_object_permissions(request, obj)
        if request.method in ('PUT', 'PATCH', 'DELETE'):
            if request.user.role == 'admin_hopital' and obj.user.hopital_id != request.user.hopital_id:
                self.permission_denied(request, message="Vous ne pouvez gérer que les laborantins de votre hôpital.")

    def perform_destroy(self, instance):
        """Désactivation au lieu de suppression."""
        instance.user.is_active = False
        instance.user.save(update_fields=['is_active'])


# ──────────────────────────────────────────────
# Gestion des patients (admin général)
# ──────────────────────────────────────────────

class PatientListView(generics.ListAPIView):
    """Liste de tous les patients (admin général uniquement)."""

    serializer_class = PatientListSerializer
    permission_classes = [IsAdminGeneral]
    filter_backends = [filters.SearchFilter]
    search_fields = ['user__first_name', 'user__last_name', 'user__email']

    def get_queryset(self):
        return Patient.objects.select_related('user').all()


class PatientDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Détail, modification et désactivation d'un patient (admin général)."""

    queryset = Patient.objects.select_related('user')
    permission_classes = [IsAdminGeneral]
    lookup_field = 'pk'

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            return PatientUpdateSerializer
        return PatientListSerializer

    def perform_destroy(self, instance):
        """Désactivation au lieu de suppression."""
        instance.user.is_active = False
        instance.user.save(update_fields=['is_active'])


# ──────────────────────────────────────────────
# Gestion des admins hôpitaux (admin général)
# ──────────────────────────────────────────────

class AdminHopitalListCreateView(generics.ListCreateAPIView):
    """Liste et création des admins hôpitaux (admin général uniquement)."""

    permission_classes = [IsAdminGeneral]

    def get_queryset(self):
        return User.objects.filter(role='admin_hopital').select_related('hopital')

    def get_serializer_class(self):
        if self.request.method == 'POST':
            return AdminHopitalCreateSerializer
        return AdminHopitalListSerializer

    def perform_create(self, serializer):
        user = serializer.save()
        from notifications.utils import create_notification
        create_notification(
            user=user,
            type='compte_cree',
            message=f"Bienvenue {user.first_name} ! Votre compte administrateur d'hôpital a été créé.",
        )


class AdminHopitalDetailView(generics.RetrieveUpdateDestroyAPIView):
    """Détail, modification et désactivation d'un admin hôpital (admin général)."""

    permission_classes = [IsAdminGeneral]
    lookup_field = 'pk'

    def get_queryset(self):
        return User.objects.filter(role='admin_hopital').select_related('hopital')

    def get_serializer_class(self):
        if self.request.method in ('PUT', 'PATCH'):
            return AdminHopitalUpdateSerializer
        return AdminHopitalListSerializer

    def perform_destroy(self, instance):
        """Désactivation au lieu de suppression."""
        instance.is_active = False
        instance.save(update_fields=['is_active'])


# ──────────────────────────────────────────────
# Import CSV de médecins
# ──────────────────────────────────────────────

class MedecinCSVImportView(APIView):
    """Import de médecins via fichier CSV."""

    permission_classes = [IsAdminGeneralOrAdminHopital]
    parser_classes = [MultiPartParser]

    def post(self, request):
        serializer = MedecinCSVImportSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)

        fichier = serializer.validated_data['fichier']

        try:
            decoded_file = fichier.read().decode('utf-8')
        except UnicodeDecodeError:
            return Response(
                {'error': "Le fichier doit être encodé en UTF-8."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        reader = csv.DictReader(io.StringIO(decoded_file), delimiter=';')
        required_columns = {'email', 'first_name', 'last_name', 'telephone', 'date_naissance', 'sexe', 'numero_ordre'}

        if not required_columns.issubset(set(reader.fieldnames or [])):
            return Response(
                {'error': f"Colonnes manquantes. Colonnes requises : {', '.join(sorted(required_columns))}"},
                status=status.HTTP_400_BAD_REQUEST,
            )

        resultats = {'crees': 0, 'erreurs': []}

        for i, row in enumerate(reader, start=2):
            try:
                # Vérifier que l'email n'existe pas déjà
                if User.objects.filter(email=row['email']).exists():
                    resultats['erreurs'].append(f"Ligne {i}: Email {row['email']} existe déjà.")
                    continue

                if Medecin.objects.filter(numero_ordre=row['numero_ordre']).exists():
                    resultats['erreurs'].append(f"Ligne {i}: Numéro d'ordre {row['numero_ordre']} existe déjà.")
                    continue

                # Déterminer l'hôpital
                if request.user.role == 'admin_hopital':
                    hopital_id = request.user.hopital_id
                else:
                    hopital_id = row.get('hopital_id')
                    if not hopital_id:
                        resultats['erreurs'].append(f"Ligne {i}: hopital_id manquant pour l'admin général.")
                        continue

                password = get_random_string(length=12)

                user = User.objects.create_user(
                    email=row['email'],
                    password=password,
                    first_name=row['first_name'],
                    last_name=row['last_name'],
                    telephone=row['telephone'],
                    date_naissance=row['date_naissance'],
                    sexe=row['sexe'],
                    role='medecin',
                    hopital_id=hopital_id,
                    is_active=True,
                    is_email_verified=True,
                )

                Medecin.objects.create(
                    user=user,
                    numero_ordre=row['numero_ordre'],
                    biographie=row.get('biographie', ''),
                )

                send_account_created_email(user, password)
                resultats['crees'] += 1

            except Exception as e:
                resultats['erreurs'].append(f"Ligne {i}: {str(e)}")

        return Response(resultats, status=status.HTTP_200_OK)


class MedecinCSVTemplateView(APIView):
    """Téléchargement du modèle CSV pour l'import de médecins."""

    permission_classes = [IsAdminGeneralOrAdminHopital]

    def get(self, request):
        response = HttpResponse(content_type='text/csv')
        response['Content-Disposition'] = 'attachment; filename="modele_import_medecins.csv"'
        response.write('\ufeff')  # BOM pour Excel

        writer = csv.writer(response, delimiter=';')
        writer.writerow([
            'email', 'first_name', 'last_name', 'telephone',
            'date_naissance', 'sexe', 'numero_ordre', 'biographie', 'hopital_id',
        ])
        writer.writerow([
            'exemple@email.com', 'Jean', 'Dupont', '+22990000000',
            '1980-01-15', 'M', 'MED-001', 'Spécialiste en cardiologie', '1',
        ])

        return response
