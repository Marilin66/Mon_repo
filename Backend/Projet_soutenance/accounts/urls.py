from django.urls import path

from . import views

app_name = 'accounts'

urlpatterns = [
    # Inscription et vérification email
    path('register/', views.PatientRegisterView.as_view(), name='register'),
    path('verify-email/<str:token>/', views.VerifyEmailView.as_view(), name='verify-email'),

    # Profil utilisateur connecté
    path('users/me/', views.UserMeView.as_view(), name='user-me'),

    # Gestion des médecins
    path('medecins/', views.MedecinListCreateView.as_view(), name='medecin-list-create'),
    path('medecins/import/', views.MedecinCSVImportView.as_view(), name='medecin-csv-import'),
    path('medecins/import-template/', views.MedecinCSVTemplateView.as_view(), name='medecin-csv-template'),
    path('medecins/<int:pk>/', views.MedecinDetailView.as_view(), name='medecin-detail'),

    # Gestion des laborantins
    path('laborantins/', views.LaborantinListCreateView.as_view(), name='laborantin-list-create'),
    path('laborantins/<int:pk>/', views.LaborantinDetailView.as_view(), name='laborantin-detail'),

    # Gestion des patients (admin général)
    path('patients/', views.PatientListView.as_view(), name='patient-list'),
    path('patients/<int:pk>/', views.PatientDetailView.as_view(), name='patient-detail'),

    # Gestion des admins hôpitaux (admin général)
    path('admin-hopitaux/', views.AdminHopitalListCreateView.as_view(), name='admin-hopital-list-create'),
    path('admin-hopitaux/<int:pk>/', views.AdminHopitalDetailView.as_view(), name='admin-hopital-detail'),
]
