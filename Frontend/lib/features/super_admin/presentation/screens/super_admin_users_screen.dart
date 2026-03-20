import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../providers/super_admin_provider.dart';

class SuperAdminUsersScreen extends ConsumerWidget {
  const SuperAdminUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Utilisateurs',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
          ),
          centerTitle: true,
          elevation: 0,
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelStyle: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            unselectedLabelStyle: GoogleFonts.poppins(
              fontWeight: FontWeight.w400,
              fontSize: 13,
            ),
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            tabs: const [
              Tab(text: 'Tous'),
              Tab(text: 'Patients'),
              Tab(text: 'Médecins'),
              Tab(text: 'Admins Hôpital'),
              Tab(text: 'Laborantins'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _AllUsersTab(ref: ref),
            _PlaceholderTab(
              title: 'Liste des patients',
              icon: Icons.person,
              color: AppColors.patient,
            ),
            _PlaceholderTab(
              title: 'Liste des médecins',
              icon: Icons.medical_services,
              color: AppColors.medecin,
            ),
            _AdminHopitauxTab(),
            _PlaceholderTab(
              title: 'Liste des laborantins',
              icon: Icons.science,
              color: AppColors.secondary,
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Tab "Tous" — agrège les admins hôpitaux comme aperçu ──────────────────

class _AllUsersTab extends StatelessWidget {
  final WidgetRef ref;

  const _AllUsersTab({required this.ref});

  @override
  Widget build(BuildContext context) {
    final adminHopitaux = ref.watch(adminHopitauxProvider);

    return adminHopitaux.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              'Erreur de chargement',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
      data: (admins) {
        if (admins.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.people_outline,
                  size: 64,
                  color: AppColors.textHint,
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucun utilisateur trouvé',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: admins.length,
          itemBuilder: (context, index) {
            final user = admins[index];
            return _UserCard(
              name: _formatName(user),
              email: (user['email'] as String?) ?? '',
              role: 'Admin Hôpital',
              roleColor: AppColors.adminHopital,
              isActive: user['is_active'] as bool? ?? true,
            );
          },
        );
      },
    );
  }

  String _formatName(Map<String, dynamic> user) {
    final firstName = (user['first_name'] as String?) ?? '';
    final lastName = (user['last_name'] as String?) ?? '';
    final full = '$firstName $lastName'.trim();
    return full.isNotEmpty
        ? full
        : (user['username'] as String?) ?? 'Utilisateur';
  }
}

// ─── Tab "Admins Hôpital" — données réelles ─────────────────────────────────

class _AdminHopitauxTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminHopitaux = ref.watch(adminHopitauxProvider);

    return adminHopitaux.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(
              'Erreur de chargement',
              style: GoogleFonts.poppins(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: () => ref.invalidate(adminHopitauxProvider),
              child: const Text('Réessayer'),
            ),
          ],
        ),
      ),
      data: (admins) {
        if (admins.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.admin_panel_settings_outlined,
                  size: 64,
                  color: AppColors.textHint,
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucun admin hôpital',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }

        return Column(
          children: [
            _CountHeader(
              count: admins.length,
              label: 'Admins Hôpital',
              icon: Icons.admin_panel_settings,
              color: AppColors.adminHopital,
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: admins.length,
                itemBuilder: (context, index) {
                  final user = admins[index];
                  final firstName =
                      (user['first_name'] as String?) ?? '';
                  final lastName =
                      (user['last_name'] as String?) ?? '';
                  final full = '$firstName $lastName'.trim();
                  final name = full.isNotEmpty
                      ? full
                      : (user['username'] as String?) ?? 'Utilisateur';

                  return _UserCard(
                    name: name,
                    email: (user['email'] as String?) ?? '',
                    role: 'Admin Hôpital',
                    roleColor: AppColors.adminHopital,
                    isActive: user['is_active'] as bool? ?? true,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─── Tab placeholder ────────────────────────────────────────────────────────

class _PlaceholderTab extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;

  const _PlaceholderTab({
    required this.title,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: color),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Chargement des données...',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Widgets partagés ───────────────────────────────────────────────────────

class _CountHeader extends StatelessWidget {
  final int count;
  final String label;
  final IconData icon;
  final Color color;

  const _CountHeader({
    required this.count,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Text(
            '$count $label',
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final String name;
  final String email;
  final String role;
  final Color roleColor;
  final bool isActive;

  const _UserCard({
    required this.name,
    required this.email,
    required this.role,
    required this.roleColor,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: AppColors.textHint.withValues(alpha: 0.3),
        ),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: roleColor.withValues(alpha: 0.15),
          child: Text(
            name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: GoogleFonts.poppins(
              fontWeight: FontWeight.w600,
              color: roleColor,
            ),
          ),
        ),
        title: Text(
          name,
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          email,
          style: GoogleFonts.poppins(
            fontSize: 12,
            color: AppColors.textSecondary,
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 4,
              ),
              decoration: BoxDecoration(
                color: roleColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                role,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: roleColor,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: isActive ? AppColors.success : AppColors.error,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
