import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';


class MedecinShell extends ConsumerWidget {
  final Widget child;

  const MedecinShell({super.key, required this.child});

  int _calculateIndex(String location) {
    if (location.startsWith('/medecin/agenda')) return 1;
    if (location.startsWith('/medecin/patients')) return 2;
    if (location.startsWith('/medecin/profile')) return 3;
    return 0;
  }

  void _onTap(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/medecin');
      case 1:
        context.go('/medecin/agenda');
      case 2:
        context.go('/medecin/patients');
      case 3:
        context.go('/medecin/profile');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _calculateIndex(
          GoRouterState.of(context).matchedLocation,
        ),
        onDestinationSelected: (index) => _onTap(index, context),
        indicatorColor: AppColors.primary.withValues(alpha: 0.15),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_today_outlined),
            selectedIcon: Icon(Icons.calendar_today),
            label: 'Agenda',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Patients',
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

class MedecinHomeContent extends StatelessWidget {
  const MedecinHomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Dashboard Médecin')),
    );
  }
}

class MedecinAgendaContent extends StatelessWidget {
  const MedecinAgendaContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Agenda')),
    );
  }
}

class MedecinPatientsContent extends StatelessWidget {
  const MedecinPatientsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Patients')),
    );
  }
}

class MedecinProfileContent extends StatelessWidget {
  const MedecinProfileContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Mon Profil')),
    );
  }
}
