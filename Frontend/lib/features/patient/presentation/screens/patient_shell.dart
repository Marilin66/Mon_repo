/// ==========================================================================
/// Shell (conteneur) de navigation du Patient
/// ==========================================================================
/// Ce fichier définit le conteneur principal de l'interface patient.
///
/// Le PatientShell encapsule toutes les pages patient dans un Scaffold
/// avec une barre de navigation en bas (NavigationBar) qui permet
/// au patient de naviguer entre les 5 sections principales :
///
/// 1. **Accueil** : Dashboard avec résumé des RDV et résultats
/// 2. **Recherche** : Recherche d'hôpitaux et de médecins + prise de RDV
/// 3. **Mes RDV** : Liste complète des rendez-vous avec filtrage
/// 4. **Résultats** : Liste des résultats d'analyses médicales
/// 5. **Profil** : Informations personnelles et déconnexion
///
/// Ce widget utilise GoRouter (ShellRoute) pour gérer la navigation
/// tout en conservant la barre de navigation visible sur toutes les pages.
///
/// Le pattern ShellRoute de GoRouter fonctionne ainsi :
/// - Le ShellRoute reçoit un [child] qui est la page active
/// - La NavigationBar détermine l'onglet sélectionné en analysant l'URL
/// - Chaque tap sur un onglet change l'URL via context.go()
/// ==========================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';

// Import des écrans de chaque section
import 'patient_home_screen.dart';
import 'patient_search_screen.dart';
import 'patient_appointments_screen.dart';
import 'patient_results_screen.dart';
import 'patient_profile_screen.dart';

/// Widget conteneur principal pour l'interface patient.
///
/// Ce ConsumerWidget enveloppe chaque page patient dans un Scaffold
/// avec une NavigationBar persistante en bas de l'écran.
///
/// Il calcule automatiquement l'onglet actif en analysant l'URL
/// courante grâce à GoRouterState.
class PatientShell extends ConsumerWidget {
  /// Le widget enfant (page active) fourni par GoRouter ShellRoute
  final Widget child;

  const PatientShell({super.key, required this.child});

  /// Détermine l'index de l'onglet sélectionné en fonction de l'URL.
  ///
  /// Par exemple :
  /// - '/patient' → index 0 (Accueil)
  /// - '/patient/search' → index 1 (Recherche)
  /// - '/patient/appointments' → index 2 (Mes RDV)
  /// - '/patient/results' → index 3 (Résultats)
  /// - '/patient/profile' → index 4 (Profil)
  int _calculateIndex(String location) {
    if (location.startsWith('/patient/search')) return 1;
    if (location.startsWith('/patient/appointments')) return 2;
    if (location.startsWith('/patient/results')) return 3;
    if (location.startsWith('/patient/profile')) return 4;
    return 0; // Par défaut : Accueil
  }

  /// Navigue vers la page correspondant à l'index de l'onglet sélectionné.
  ///
  /// Utilise context.go() de GoRouter pour changer de route
  /// sans empiler les pages dans le navigateur.
  void _onTap(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/patient');
      case 1:
        context.go('/patient/search');
      case 2:
        context.go('/patient/appointments');
      case 3:
        context.go('/patient/results');
      case 4:
        context.go('/patient/profile');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      // Le corps affiche la page active fournie par GoRouter
      body: child,

      // Barre de navigation en bas de l'écran avec 5 onglets
      bottomNavigationBar: NavigationBar(
        // L'index sélectionné est calculé dynamiquement depuis l'URL
        selectedIndex: _calculateIndex(
          GoRouterState.of(context).matchedLocation,
        ),
        // Callback quand un onglet est sélectionné
        onDestinationSelected: (index) => _onTap(index, context),
        // Couleur de l'indicateur de sélection
        indicatorColor: AppColors.primary.withValues(alpha: 0.15),
        // Définition des 5 onglets avec icônes et labels
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Accueil',
          ),
          NavigationDestination(
            icon: Icon(Icons.search),
            selectedIcon: Icon(Icons.search),
            label: 'Recherche',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Mes RDV',
          ),
          NavigationDestination(
            icon: Icon(Icons.science_outlined),
            selectedIcon: Icon(Icons.science),
            label: 'Résultats',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════════════════════
// Widgets de contenu pour chaque onglet
// ══════════════════════════════════════════════════════════════════════════════
// Ces widgets sont référencés par le routeur (app_router.dart) dans les
// routes du ShellRoute patient. Chaque widget délègue simplement
// l'affichage au vrai écran correspondant.
// ══════════════════════════════════════════════════════════════════════════════

/// Contenu de l'onglet Accueil — affiche le dashboard patient
class PatientHomeContent extends StatelessWidget {
  const PatientHomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const PatientHomeScreen();
  }
}

/// Contenu de l'onglet Recherche — permet de chercher hôpitaux et médecins
class PatientSearchContent extends StatelessWidget {
  const PatientSearchContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const PatientSearchScreen();
  }
}

/// Contenu de l'onglet Mes RDV — liste les rendez-vous du patient
class PatientAppointmentsContent extends StatelessWidget {
  const PatientAppointmentsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const PatientAppointmentsScreen();
  }
}

/// Contenu de l'onglet Résultats — liste les résultats médicaux
class PatientResultsContent extends StatelessWidget {
  const PatientResultsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const PatientResultsScreen();
  }
}

/// Contenu de l'onglet Profil — affiche et permet de modifier le profil
class PatientProfileContent extends StatelessWidget {
  const PatientProfileContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const PatientProfileScreen();
  }
}
