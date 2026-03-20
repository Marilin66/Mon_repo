import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/patient/presentation/screens/patient_shell.dart';
import '../../features/medecin/presentation/screens/medecin_shell.dart';
import '../../features/admin_hopital/presentation/screens/admin_hopital_shell.dart';
import '../../features/super_admin/presentation/screens/super_admin_shell.dart';
import '../constants/app_constants.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authProvider);

  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final isLoading = authState.status == AuthStatus.loading ||
          authState.status == AuthStatus.initial;
      final isAuthenticated = authState.status == AuthStatus.authenticated;
      final isOnAuth = state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      final isOnSplash = state.matchedLocation == '/';

      // En chargement → splash
      if (isLoading && !isOnSplash) return '/';

      // Non connecté et pas sur une page auth → login
      if (!isAuthenticated && !isLoading && !isOnAuth) return '/login';

      // Connecté et sur une page auth → rediriger selon le rôle
      if (isAuthenticated && (isOnAuth || isOnSplash)) {
        return _getHomeRoute(authState.user?.role);
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),

      // Patient
      ShellRoute(
        builder: (context, state, child) => PatientShell(child: child),
        routes: [
          GoRoute(
            path: '/patient',
            builder: (context, state) => const PatientHomeContent(),
          ),
          GoRoute(
            path: '/patient/search',
            builder: (context, state) => const PatientSearchContent(),
          ),
          GoRoute(
            path: '/patient/appointments',
            builder: (context, state) => const PatientAppointmentsContent(),
          ),
          GoRoute(
            path: '/patient/results',
            builder: (context, state) => const PatientResultsContent(),
          ),
          GoRoute(
            path: '/patient/profile',
            builder: (context, state) => const PatientProfileContent(),
          ),
        ],
      ),

      // Médecin
      ShellRoute(
        builder: (context, state, child) => MedecinShell(child: child),
        routes: [
          GoRoute(
            path: '/medecin',
            builder: (context, state) => const MedecinHomeContent(),
          ),
          GoRoute(
            path: '/medecin/agenda',
            builder: (context, state) => const MedecinAgendaContent(),
          ),
          GoRoute(
            path: '/medecin/patients',
            builder: (context, state) => const MedecinPatientsContent(),
          ),
          GoRoute(
            path: '/medecin/profile',
            builder: (context, state) => const MedecinProfileContent(),
          ),
        ],
      ),

      // Admin Hôpital
      ShellRoute(
        builder: (context, state, child) => AdminHopitalShell(child: child),
        routes: [
          GoRoute(
            path: '/admin-hopital',
            builder: (context, state) => const AdminHopitalHomeContent(),
          ),
          GoRoute(
            path: '/admin-hopital/medecins',
            builder: (context, state) => const AdminHopitalMedecinsContent(),
          ),
          GoRoute(
            path: '/admin-hopital/services',
            builder: (context, state) => const AdminHopitalServicesContent(),
          ),
          GoRoute(
            path: '/admin-hopital/messages',
            builder: (context, state) => const AdminHopitalMessagesContent(),
          ),
          GoRoute(
            path: '/admin-hopital/settings',
            builder: (context, state) => const AdminHopitalSettingsContent(),
          ),
        ],
      ),

      // Super Admin
      ShellRoute(
        builder: (context, state, child) => SuperAdminShell(child: child),
        routes: [
          GoRoute(
            path: '/super-admin',
            builder: (context, state) => const SuperAdminHomeContent(),
          ),
          GoRoute(
            path: '/super-admin/hopitaux',
            builder: (context, state) => const SuperAdminHopitauxContent(),
          ),
          GoRoute(
            path: '/super-admin/users',
            builder: (context, state) => const SuperAdminUsersContent(),
          ),
          GoRoute(
            path: '/super-admin/settings',
            builder: (context, state) => const SuperAdminSettingsContent(),
          ),
        ],
      ),
    ],
  );
});

String _getHomeRoute(String? role) {
  switch (role) {
    case AppConstants.rolePatient:
      return '/patient';
    case AppConstants.roleMedecin:
      return '/medecin';
    case AppConstants.roleAdminHopital:
      return '/admin-hopital';
    case AppConstants.roleAdminGeneral:
      return '/super-admin';
    default:
      return '/login';
  }
}
