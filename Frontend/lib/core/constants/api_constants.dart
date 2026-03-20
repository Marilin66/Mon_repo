class ApiConstants {
  ApiConstants._();

  // Base URL — à changer selon l'environnement
  static const String baseUrl = 'http://10.0.2.2:8000/api'; // Android emulator
  static const String baseUrlWeb = 'http://localhost:8000/api';

  // Auth
  static const String login = '/token/';
  static const String refreshToken = '/token/refresh/';
  static const String register = '/accounts/register/';
  static const String verifyEmail = '/accounts/verify-email';
  static const String userMe = '/accounts/users/me/';

  // Médecins
  static const String medecins = '/accounts/medecins/';
  static const String medecinsImport = '/accounts/medecins/import/';
  static const String medecinsImportTemplate = '/accounts/medecins/import-template/';

  // Laborantins
  static const String laborantins = '/accounts/laborantins/';

  // Patients
  static const String patients = '/accounts/patients/';

  // Admin Hôpitaux
  static const String adminHopitaux = '/accounts/admin-hopitaux/';

  // Hôpitaux
  static const String hopitaux = '/hopitaux/';
  static const String services = '/services/';

  // Demandes de service
  static const String demandes = '/demandes/';

  // Rendez-vous
  static const String disponibilites = '/disponibilites/';
  static const String rendezvous = '/rendezvous/';
  static const String consultations = '/consultations/';

  // Résultats
  static const String resultats = '/resultats/';

  // Messagerie
  static const String conversations = '/conversations/';
  static const String messages = '/messages/';

  // Chatbot
  static const String chatbotAsk = '/chatbot/ask/';

  // Notifications
  static const String notifications = '/notifications/';
}
