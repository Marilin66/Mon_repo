// ==========================================================================
// Ecran des Rendez-vous du Patient
// ==========================================================================
// Cet ecran affiche la liste complete des rendez-vous du patient connecte.
//
// Fonctionnalites :
// 1. Filtrage par statut via des chips (Tous, En attente, Confirme, etc.)
// 2. Affichage detaille de chaque RDV (medecin, date, duree, motif, statut)
// 3. Annulation avec motif obligatoire
// 4. Pull-to-refresh pour rafraichir les donnees
// ==========================================================================

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/helpers.dart';
import '../providers/patient_provider.dart';

/// Widget principal de l'ecran des rendez-vous.
/// ConsumerStatefulWidget car on maintient l'etat du filtre localement.
class PatientAppointmentsScreen extends ConsumerStatefulWidget {
  const PatientAppointmentsScreen({super.key});

  @override
  ConsumerState<PatientAppointmentsScreen> createState() =>
      _PatientAppointmentsScreenState();
}

class _PatientAppointmentsScreenState
    extends ConsumerState<PatientAppointmentsScreen> {
  // Le filtre de statut selectionne (null = "Tous")
  String? _selectedStatut;

  // Liste des filtres disponibles (cle API -> label affiche)
  final _filtres = <String?, String>{
    null: 'Tous',
    'en_attente': 'En attente',
    'confirme': 'Confirme',
    'termine': 'Termine',
    'annule': 'Annule',
  };

  @override
  Widget build(BuildContext context) {
    // Ecouter le provider de rendez-vous pour l'affichage reactif
    final rdvAsync = ref.watch(patientRendezvousProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Mes Rendez-vous',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          // Bouton de rafraichissement
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(patientRendezvousProvider.notifier).refresh(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Section des filtres (chips de statut)
          _buildFilterChips(),

          // Liste des rendez-vous
          Expanded(
            child: rdvAsync.when(
              // Etat de chargement
              loading: () =>
                  const Center(child: CircularProgressIndicator()),

              // Etat d'erreur avec bouton reessayer
              error: (error, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.error_outline,
                        size: 48, color: AppColors.error),
                    const SizedBox(height: 12),
                    Text(
                      'Erreur de chargement',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      child: Text(
                        error.toString(),
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => ref
                          .read(patientRendezvousProvider.notifier)
                          .refresh(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reessayer'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),

              // Etat avec donnees
              data: (rdvList) {
                if (rdvList.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.calendar_today_outlined,
                          size: 64,
                          color: AppColors.textHint,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _selectedStatut == null
                              ? 'Aucun rendez-vous'
                              : 'Aucun rendez-vous avec ce statut',
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                // Liste avec pull-to-refresh
                return RefreshIndicator(
                  onRefresh: () => ref
                      .read(patientRendezvousProvider.notifier)
                      .refresh(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: rdvList.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final rdv = rdvList[index];
                      return _RendezVousDetailCard(
                        rdv: rdv,
                        onAnnuler: () =>
                            _showAnnulationDialog(context, rdv.id),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // Construit la rangee de chips pour filtrer les RDV par statut
  Widget _buildFilterChips() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: AppColors.surface,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _filtres.entries.map((entry) {
            final isSelected = _selectedStatut == entry.key;

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(entry.value),
                labelStyle: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight:
                      isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: isSelected ? Colors.white : AppColors.textPrimary,
                ),
                selected: isSelected,
                selectedColor: AppColors.primary,
                backgroundColor: AppColors.background,
                checkmarkColor: Colors.white,
                side: BorderSide(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textHint.withValues(alpha: 0.3),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                onSelected: (_) {
                  setState(() => _selectedStatut = entry.key);
                  ref
                      .read(patientRendezvousProvider.notifier)
                      .filterByStatut(entry.key);
                },
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Affiche un dialogue demandant le motif d'annulation
  void _showAnnulationDialog(BuildContext context, int rdvId) {
    final commentaireController = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          'Annuler le rendez-vous',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Veuillez indiquer le motif :',
              style: GoogleFonts.poppins(fontSize: 14),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: commentaireController,
              maxLines: 3,
              style: GoogleFonts.poppins(fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Motif de l\'annulation...',
                hintStyle: GoogleFonts.poppins(color: AppColors.textHint),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide:
                      const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Retour',
              style: GoogleFonts.poppins(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () async {
              final commentaire = commentaireController.text.trim();

              if (commentaire.isEmpty) {
                Helpers.showSnackBar(
                  context,
                  'Veuillez saisir un motif',
                  isError: true,
                );
                return;
              }

              Navigator.pop(dialogContext);

              final success = await ref
                  .read(patientRendezvousProvider.notifier)
                  .annulerRendezvous(rdvId, commentaire);

              if (context.mounted) {
                Helpers.showSnackBar(
                  context,
                  success
                      ? 'Rendez-vous annule'
                      : 'Erreur lors de l\'annulation',
                  isError: !success,
                );
              }
            },
            child: Text(
              'Confirmer',
              style: GoogleFonts.poppins(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Carte detaillee d'un rendez-vous
// ============================================================================
// Affiche le statut, le medecin, la date/heure, la duree, le motif,
// le commentaire d'annulation et un bouton d'annulation si applicable.
// ============================================================================

class _RendezVousDetailCard extends StatelessWidget {
  final dynamic rdv;
  final VoidCallback onAnnuler;

  const _RendezVousDetailCard({
    required this.rdv,
    required this.onAnnuler,
  });

  @override
  Widget build(BuildContext context) {
    // Parser la date ISO en DateTime pour le formatage
    DateTime? dateTime;
    try {
      dateTime = DateTime.parse(rdv.dateHeure);
    } catch (_) {
      dateTime = null;
    }

    // Couleur et label du statut
    final statusColor = Helpers.getStatusColor(rdv.statut);
    final statusLabel = Helpers.getStatusLabel(rdv.statut);

    // Un RDV est annulable seulement s'il est en_attente ou confirme
    final isAnnulable =
        rdv.statut == 'en_attente' || rdv.statut == 'confirme';

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
            color: AppColors.textHint.withValues(alpha: 0.2)),
      ),
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tete : indicateur de statut + nom du medecin
            Row(
              children: [
                // Barre verticale coloree selon le statut
                Container(
                  width: 4,
                  height: 44,
                  decoration: BoxDecoration(
                    color: statusColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Nom du medecin
                      Text(
                        'Dr. ${rdv.medecinNom}',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      // Date et heure formatees
                      if (dateTime != null)
                        Text(
                          '${Helpers.formatDate(dateTime)} a ${Helpers.formatTime(dateTime)}',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                // Badge du statut
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    statusLabel,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Duree du rendez-vous
            _InfoRow(
              icon: Icons.timer_outlined,
              text: '${rdv.duree} minutes',
            ),

            // Motif de consultation
            if (rdv.motif.isNotEmpty)
              _InfoRow(
                icon: Icons.notes_outlined,
                text: rdv.motif,
              ),

            // Indicateur de consultation associee
            if (rdv.hasConsultation)
              _InfoRow(
                icon: Icons.medical_information_outlined,
                text: 'Consultation disponible',
              ),

            // Commentaire d'annulation/refus
            if (rdv.commentaireAnnulation.isNotEmpty &&
                (rdv.statut == 'annule' || rdv.statut == 'refuse')) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.15),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        size: 16, color: AppColors.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Motif : ${rdv.commentaireAnnulation}',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Bouton d'annulation (si le RDV est annulable)
            if (isAnnulable) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onAnnuler,
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: Text(
                    'Annuler ce rendez-vous',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.error),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// Ligne d'information avec icone et texte
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
