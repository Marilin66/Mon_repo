// ==========================================================================
// Ecran d'accueil (Dashboard) du Patient
// ==========================================================================
// Page principale apres connexion du patient.
// Affiche : message de bienvenue, actions rapides, prochains RDV,
// derniers resultats medicaux.
// ==========================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/helpers.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/patient_provider.dart';

// Widget principal du dashboard patient (ConsumerWidget pour Riverpod)
class PatientHomeScreen extends ConsumerWidget {
  const PatientHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Recuperer l'utilisateur connecte depuis le provider d'auth
    final user = ref.watch(authProvider).user;

    // Ecouter les providers RDV et resultats (AsyncValue = loading/error/data)
    final rdvAsync = ref.watch(patientRendezvousProvider);
    final resultatsAsync = ref.watch(patientResultatsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,

      // Barre d'application
      appBar: AppBar(
        title: Text(
          'Accueil',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          // Bouton rafraichissement pour recharger toutes les donnees
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.read(patientRendezvousProvider.notifier).refresh();
              ref.read(patientResultatsProvider.notifier).refresh();
            },
          ),
        ],
      ),

      // Corps avec pull-to-refresh
      body: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            ref.read(patientRendezvousProvider.notifier).refresh(),
            ref.read(patientResultatsProvider.notifier).refresh(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section 1 : Message de bienvenue
              _buildWelcomeSection(user?.firstName ?? 'Patient'),
              const SizedBox(height: 24),

              // Section 2 : Actions rapides (3 cartes cliquables)
              _buildQuickActions(context),
              const SizedBox(height: 28),

              // Section 3 : Prochains rendez-vous
              _buildSectionHeader(
                context,
                title: 'Prochains rendez-vous',
                onSeeAll: () => context.go('/patient/appointments'),
              ),
              const SizedBox(height: 12),
              _buildRendezvousSection(rdvAsync),
              const SizedBox(height: 28),

              // Section 4 : Derniers resultats
              _buildSectionHeader(
                context,
                title: 'Derniers resultats',
                onSeeAll: () => context.go('/patient/results'),
              ),
              const SizedBox(height: 12),
              _buildResultatsSection(resultatsAsync),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Section de bienvenue avec degrade bleu
  // --------------------------------------------------------------------------
  Widget _buildWelcomeSection(String firstName) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bonjour, $firstName !',
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Votre sante, notre priorite',
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }

  // --------------------------------------------------------------------------
  // Actions rapides : Prendre RDV, Resultats, Hopitaux
  // --------------------------------------------------------------------------
  Widget _buildQuickActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _QuickActionCard(
            icon: Icons.calendar_month,
            label: 'Prendre\nRDV',
            color: AppColors.primary,
            onTap: () => context.go('/patient/search'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.science,
            label: 'Mes\nResultats',
            color: AppColors.secondary,
            onTap: () => context.go('/patient/results'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _QuickActionCard(
            icon: Icons.local_hospital,
            label: 'Chercher\nHopital',
            color: AppColors.medecin,
            onTap: () => context.go('/patient/search'),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // En-tete de section avec bouton "Voir tout"
  // --------------------------------------------------------------------------
  Widget _buildSectionHeader(
    BuildContext context, {
    required String title,
    required VoidCallback onSeeAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        TextButton(
          onPressed: onSeeAll,
          child: Text(
            'Voir tout',
            style: GoogleFonts.poppins(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }

  // --------------------------------------------------------------------------
  // Section RDV : affiche les 3 prochains (en_attente ou confirme)
  // --------------------------------------------------------------------------
  Widget _buildRendezvousSection(AsyncValue rdvAsync) {
    return rdvAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, _) => _buildErrorWidget(error.toString()),
      data: (rdvList) {
        // Filtrer : garder que les RDV a venir, limiter a 3
        final upcoming = rdvList
            .where((r) => r.statut == 'en_attente' || r.statut == 'confirme')
            .take(3)
            .toList();

        if (upcoming.isEmpty) {
          return _buildEmptyWidget(
            icon: Icons.calendar_today_outlined,
            message: 'Aucun rendez-vous a venir',
          );
        }

        return Column(
          children: upcoming.map((rdv) => _RendezVousCard(rdv: rdv)).toList(),
        );
      },
    );
  }

  // --------------------------------------------------------------------------
  // Section resultats : affiche les 3 derniers
  // --------------------------------------------------------------------------
  Widget _buildResultatsSection(AsyncValue resultatsAsync) {
    return resultatsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (error, _) => _buildErrorWidget(error.toString()),
      data: (resultats) {
        final recent = resultats.take(3).toList();

        if (recent.isEmpty) {
          return _buildEmptyWidget(
            icon: Icons.science_outlined,
            message: 'Aucun resultat disponible',
          );
        }

        return Column(
          children: recent.map((r) => _ResultatCard(resultat: r)).toList(),
        );
      },
    );
  }

  // Widget affiche quand une section est vide
  Widget _buildEmptyWidget({
    required IconData icon,
    required String message,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textHint.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, size: 40, color: AppColors.textHint),
          const SizedBox(height: 10),
          Text(
            message,
            style: GoogleFonts.poppins(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // Widget affiche en cas d'erreur
  Widget _buildErrorWidget(String error) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Erreur : $error',
        style: GoogleFonts.poppins(fontSize: 13, color: AppColors.error),
        textAlign: TextAlign.center,
      ),
    );
  }
}

// ============================================================================
// Carte d'action rapide (Prendre RDV, Resultats, Hopitaux)
// ============================================================================
class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.10),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // Cercle colore avec l'icone
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(height: 10),
            // Label de l'action
            Text(
              label,
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// Carte de rendez-vous (pour le dashboard)
// ============================================================================
class _RendezVousCard extends StatelessWidget {
  final dynamic rdv;

  const _RendezVousCard({required this.rdv});

  @override
  Widget build(BuildContext context) {
    // Parser la date ISO pour l'affichage
    DateTime? dateTime;
    try {
      dateTime = DateTime.parse(rdv.dateHeure);
    } catch (_) {
      dateTime = null;
    }

    final statusColor = Helpers.getStatusColor(rdv.statut);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textHint.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          // Barre verticale coloree selon le statut
          Container(
            width: 4,
            height: 50,
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 14),

          // Infos du RDV
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dr. ${rdv.medecinNom}',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                if (dateTime != null)
                  Text(
                    '${Helpers.formatDate(dateTime)} a ${Helpers.formatTime(dateTime)}',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                if (rdv.motif.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    rdv.motif,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),

          // Badge statut
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              Helpers.getStatusLabel(rdv.statut),
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: statusColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Carte de resultat medical (pour le dashboard)
// ============================================================================
class _ResultatCard extends StatelessWidget {
  final dynamic resultat;

  const _ResultatCard({required this.resultat});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.textHint.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          // Icone resultat
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.description_outlined,
              color: AppColors.secondary,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),

          // Details du resultat
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  resultat.titre,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '${resultat.dateAnalyse} - ${resultat.laboratoire}',
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          const Icon(Icons.chevron_right, color: AppColors.textHint),
        ],
      ),
    );
  }
}
