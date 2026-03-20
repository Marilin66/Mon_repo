import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';


class AdminHopitalShell extends ConsumerWidget {
  final Widget child;

  const AdminHopitalShell({super.key, required this.child});

  int _calculateIndex(String location) {
    if (location.startsWith('/admin-hopital/medecins')) return 1;
    if (location.startsWith('/admin-hopital/services')) return 2;
    if (location.startsWith('/admin-hopital/messages')) return 3;
    if (location.startsWith('/admin-hopital/settings')) return 4;
    return 0;
  }

  void _onTap(int index, BuildContext context) {
    switch (index) {
      case 0:
        context.go('/admin-hopital');
      case 1:
        context.go('/admin-hopital/medecins');
      case 2:
        context.go('/admin-hopital/services');
      case 3:
        context.go('/admin-hopital/messages');
      case 4:
        context.go('/admin-hopital/settings');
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
            icon: Icon(Icons.medical_services_outlined),
            selectedIcon: Icon(Icons.medical_services),
            label: 'Médecins',
          ),
          NavigationDestination(
            icon: Icon(Icons.local_hospital_outlined),
            selectedIcon: Icon(Icons.local_hospital),
            label: 'Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.message_outlined),
            selectedIcon: Icon(Icons.message),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Paramètres',
          ),
        ],
      ),
    );
  }
}

class AdminHopitalHomeContent extends StatelessWidget {
  const AdminHopitalHomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Dashboard Admin Hôpital')),
    );
  }
}

class AdminHopitalMedecinsContent extends StatelessWidget {
  const AdminHopitalMedecinsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Médecins')),
    );
  }
}

class AdminHopitalServicesContent extends StatelessWidget {
  const AdminHopitalServicesContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Services')),
    );
  }
}

class AdminHopitalMessagesContent extends StatelessWidget {
  const AdminHopitalMessagesContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Messages')),
    );
  }
}

class AdminHopitalSettingsContent extends StatelessWidget {
  const AdminHopitalSettingsContent({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text('Paramètres')),
    );
  }
}
