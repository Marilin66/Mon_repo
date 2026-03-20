import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/helpers.dart';
import '../providers/patient_provider.dart';

/// ==========================================================================
/// Écran des résultats médicaux du patient
/// ==========================================================================
/// Cet écran affiche la liste de tous les résultats d'analyses médicales
/// du patient connecté. Chaque résultat est présenté sous forme de carte
/// avec les informations clés : titre, laboratoire, dates, code d'accès
/// et liste des médecins avec lesquels le résultat est partagé.
/// ==========================================================================
class PatientResultsScreen extends ConsumerWidget {
  const PatientResultsScreen({super.key});

  /// Tente de parser une date au format ISO et la formate en dd/MM/yyyy.
  /// Retourne une chaîne vide si le parsing échoue.
  String _formaterDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM/yyyy', 'fr_FR').format(date);
    } catch (_) {
      // Si le format n'est pas reconnu, on retourne la chaîne brute
      return dateStr;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    /// Observation du provider des résultats médicaux
    final resultatsAsync = ref.watch(patientResultatsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Mes Résultats',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        actions: [
          /// Bouton de rafraîchissement dans l'AppBar
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(patientResultatsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: resultatsAsync.when(
        /// --- État de chargement ---
        loading: () => const Center(child: CircularProgressIndicator()),

        /// --- État d'erreur avec bouton de réessai ---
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
                onPressed: () =>
                    ref.read(patientResultatsProvider.notifier).refresh(),
                icon: const Icon(Icons.refresh),
                label: const Text('Réessayer'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                ),
              ),
            ],
          ),
        ),

        /// --- État avec données ---
        data: (resultats) {
          /// Affichage de l'état vide si aucun résultat disponible
          if (resultats.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.science_outlined,
                    size: 64,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Aucun résultat disponible',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          }

          /// Liste des résultats avec rafraîchissement par glissement
          return RefreshIndicator(
            onRefresh: () =>
                ref.read(patientResultatsProvider.notifier).refresh(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: resultats.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final resultat = resultats[index];

                /// Formatage des dates d'analyse et de dépôt
                final dateAnalyse = _formaterDate(resultat.dateAnalyse);
                final dateDepot = _formaterDate(resultat.dateDepot);

                /// Choix de l'icône selon que le fichier est un PDF ou autre
                final bool estPdf = resultat.fichier.endsWith('.pdf');
                final IconData icone =
                    estPdf ? Icons.description : Icons.science;
                final Color iconeCouleur =
                    estPdf ? AppColors.primary : AppColors.secondary;

                return Card(
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: AppColors.textHint.withValues(alpha: 0.2),
                    ),
                  ),
                  color: AppColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// --- En-tête : icône + titre ---
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            /// Icône avec fond coloré arrondi
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: iconeCouleur.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                icone,
                                color: iconeCouleur,
                                size: 24,
                              ),
                            ),
                            const SizedBox(width: 12),

                            /// Titre du résultat et date d'analyse
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    resultat.titre.isNotEmpty
                                        ? resultat.titre
                                        : 'Résultat #${resultat.id}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  if (dateAnalyse.isNotEmpty)
                                    Text(
                                      'Analyse : $dateAnalyse',
                                      style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        /// --- Informations détaillées ---
                        /// Laboratoire
                        if (resultat.laboratoire.isNotEmpty)
                          _InfoRow(
                            icon: Icons.local_hospital_outlined,
                            text: resultat.laboratoire,
                          ),

                        /// Date de dépôt
                        if (dateDepot.isNotEmpty)
                          _InfoRow(
                            icon: Icons.calendar_today_outlined,
                            text: 'Dépôt : $dateDepot',
                          ),

                        /// Code d'accès avec possibilité de copier
                        if (resultat.codeAcces.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.key_outlined,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Code : ${resultat.codeAcces}',
                                    style: GoogleFonts.poppins(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),

                                /// Bouton copier le code d'accès
                                InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  onTap: () {
                                    Clipboard.setData(
                                      ClipboardData(
                                          text: resultat.codeAcces),
                                    );
                                    Helpers.showSnackBar(
                                      context,
                                      'Code d\'accès copié !',
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      Icons.copy,
                                      size: 16,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                        /// --- Médecins partagés affichés sous forme de chips ---
                        if (resultat.medecinsPartages.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Partagé avec :',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: resultat.medecinsPartages.map((medecin) {
                              return Chip(
                                avatar: Icon(
                                  Icons.person_outline,
                                  size: 16,
                                  color: AppColors.medecin,
                                ),
                                label: Text(
                                  medecin.nom,
                                  style: GoogleFonts.poppins(fontSize: 12),
                                ),
                                backgroundColor:
                                    AppColors.medecin.withValues(alpha: 0.08),
                                side: BorderSide.none,
                                visualDensity: VisualDensity.compact,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                              );
                            }).toList(),
                          ),
                        ],

                        const SizedBox(height: 12),

                        /// --- Bouton de téléchargement / consultation du fichier ---
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () {
                              /// Pour l'instant on affiche un SnackBar
                              /// car url_launcher n'est pas encore intégré
                              Helpers.showSnackBar(
                                context,
                                'Téléchargement en cours...',
                              );
                            },
                            icon: Icon(
                              estPdf
                                  ? Icons.picture_as_pdf
                                  : Icons.download,
                              size: 18,
                            ),
                            label: Text(
                              estPdf ? 'Voir le fichier' : 'Télécharger',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// Widget réutilisable pour afficher une ligne d'information
/// avec une icône et un texte descriptif.
class _InfoRow extends StatelessWidget {
  /// Icône affichée à gauche
  final IconData icon;

  /// Texte descriptif affiché à droite de l'icône
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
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
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
