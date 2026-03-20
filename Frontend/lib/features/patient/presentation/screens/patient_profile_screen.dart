import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/helpers.dart';
import '../../../../core/utils/validators.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/patient_provider.dart';

/// Écran de profil du patient.
/// Affiche les informations personnelles et médicales du patient
/// et permet la modification du profil via un bottom sheet.
class PatientProfileScreen extends ConsumerWidget {
  const PatientProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Récupérer l'utilisateur connecté depuis le provider d'authentification
    final user = ref.watch(authProvider).user;

    // Extraire le profil patient (informations médicales)
    final patientProfile = user?.patientProfile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Mon Profil',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        children: [
          // ── Section en-tête du profil ──
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Avatar avec les initiales du patient
                CircleAvatar(
                  radius: 40,
                  backgroundColor: AppColors.patient.withValues(alpha: 0.15),
                  child: Text(
                    user != null
                        ? Helpers.getInitials(user.firstName, user.lastName)
                        : 'P',
                    style: GoogleFonts.poppins(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: AppColors.patient,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Nom complet du patient
                Text(
                  user?.fullName ?? '',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                // Adresse email du patient
                Text(
                  user?.email ?? '',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                // Badge du rôle "Patient"
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.patient.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Patient',
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.patient,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── Section informations personnelles ──
          _buildSectionTitle('Informations personnelles'),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Prénom
                _buildInfoTile(
                  icon: Icons.person_outline,
                  label: 'Prénom',
                  value: user?.firstName ?? '',
                ),
                const Divider(height: 1, indent: 56),
                // Nom de famille
                _buildInfoTile(
                  icon: Icons.person,
                  label: 'Nom',
                  value: user?.lastName ?? '',
                ),
                const Divider(height: 1, indent: 56),
                // Email
                _buildInfoTile(
                  icon: Icons.email_outlined,
                  label: 'Email',
                  value: user?.email ?? '',
                ),
                const Divider(height: 1, indent: 56),
                // Numéro de téléphone
                _buildInfoTile(
                  icon: Icons.phone_outlined,
                  label: 'Téléphone',
                  value: user?.telephone ?? '',
                ),
                const Divider(height: 1, indent: 56),
                // Date de naissance
                _buildInfoTile(
                  icon: Icons.cake_outlined,
                  label: 'Date de naissance',
                  value: user?.dateNaissance ?? 'Non renseigné',
                ),
                const Divider(height: 1, indent: 56),
                // Sexe du patient
                _buildInfoTile(
                  icon: Icons.wc_outlined,
                  label: 'Sexe',
                  value: user?.sexe ?? '',
                ),
                const Divider(height: 1, indent: 56),
                // Adresse postale
                _buildInfoTile(
                  icon: Icons.location_on_outlined,
                  label: 'Adresse',
                  value: user?.adresse.isNotEmpty == true
                      ? user!.adresse
                      : 'Non renseigné',
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── Section informations médicales ──
          _buildSectionTitle('Informations médicales'),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Groupe sanguin du patient
                _buildInfoTile(
                  icon: Icons.bloodtype_outlined,
                  label: 'Groupe sanguin',
                  value: patientProfile?['groupe_sanguin'] ?? 'Non renseigné',
                ),
                const Divider(height: 1, indent: 56),
                // Allergies connues
                _buildInfoTile(
                  icon: Icons.warning_amber_outlined,
                  label: 'Allergies',
                  value: patientProfile?['allergies'] ?? 'Aucune',
                ),
                const Divider(height: 1, indent: 56),
                // Numéro de sécurité sociale
                _buildInfoTile(
                  icon: Icons.badge_outlined,
                  label: 'Numéro de sécurité sociale',
                  value: patientProfile?['numero_secu'] ?? 'Non renseigné',
                ),
                const Divider(height: 1, indent: 56),
                // Nom du contact d'urgence
                _buildInfoTile(
                  icon: Icons.contact_emergency_outlined,
                  label: 'Contact d\'urgence (nom)',
                  value: patientProfile?['contact_urgence_nom'] ??
                      'Non renseigné',
                ),
                const Divider(height: 1, indent: 56),
                // Téléphone du contact d'urgence
                _buildInfoTile(
                  icon: Icons.phone_in_talk_outlined,
                  label: 'Contact d\'urgence (tél)',
                  value: patientProfile?['contact_urgence_tel'] ??
                      'Non renseigné',
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // ── Section actions ──
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              children: [
                // Bouton pour modifier le profil
                ListTile(
                  leading: const Icon(Icons.edit_outlined,
                      color: AppColors.primary),
                  title: Text(
                    'Modifier le profil',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                  ),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppColors.textHint),
                  onTap: () => _showEditProfileSheet(context, ref),
                ),
                const Divider(height: 1, indent: 56),
                // Bouton de déconnexion (en rouge)
                ListTile(
                  leading: const Icon(Icons.logout, color: AppColors.error),
                  title: Text(
                    'Déconnexion',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w500,
                      color: AppColors.error,
                    ),
                  ),
                  onTap: () => _showLogoutDialog(context, ref),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Construit le titre d'une section (ex: "Informations personnelles")
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: GoogleFonts.poppins(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  /// Construit une ligne d'information avec icône, libellé et valeur
  Widget _buildInfoTile({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 12,
          color: AppColors.textSecondary,
        ),
      ),
      subtitle: Text(
        value,
        style: GoogleFonts.poppins(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  /// Affiche le bottom sheet de modification du profil patient
  void _showEditProfileSheet(BuildContext context, WidgetRef ref) {
    final user = ref.read(authProvider).user;
    if (user == null) return;

    // Clé du formulaire pour la validation
    final formKey = GlobalKey<FormState>();

    // Contrôleurs de texte initialisés avec les valeurs actuelles
    final firstNameCtrl = TextEditingController(text: user.firstName);
    final lastNameCtrl = TextEditingController(text: user.lastName);
    final telephoneCtrl = TextEditingController(text: user.telephone);
    final adresseCtrl = TextEditingController(text: user.adresse);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        // Limiter la hauteur du bottom sheet à 90% de l'écran
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            // Ajouter un padding pour le clavier
            bottom: MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: Form(
            key: formKey,
            child: ListView(
              shrinkWrap: true,
              children: [
                // Barre de poignée du bottom sheet
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textHint,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                // Titre du bottom sheet
                Text(
                  'Modifier le profil',
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                // Champ prénom
                TextFormField(
                  controller: firstNameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Prénom',
                    labelStyle: GoogleFonts.poppins(),
                    prefixIcon: const Icon(Icons.person_outline),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  style: GoogleFonts.poppins(),
                  validator: (value) => Validators.required(value, 'Le prénom'),
                ),
                const SizedBox(height: 16),
                // Champ nom de famille
                TextFormField(
                  controller: lastNameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Nom',
                    labelStyle: GoogleFonts.poppins(),
                    prefixIcon: const Icon(Icons.person),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  style: GoogleFonts.poppins(),
                  validator: (value) => Validators.required(value, 'Le nom'),
                ),
                const SizedBox(height: 16),
                // Champ numéro de téléphone
                TextFormField(
                  controller: telephoneCtrl,
                  decoration: InputDecoration(
                    labelText: 'Téléphone',
                    labelStyle: GoogleFonts.poppins(),
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  style: GoogleFonts.poppins(),
                  keyboardType: TextInputType.phone,
                  validator: Validators.telephone,
                ),
                const SizedBox(height: 16),
                // Champ adresse postale
                TextFormField(
                  controller: adresseCtrl,
                  decoration: InputDecoration(
                    labelText: 'Adresse',
                    labelStyle: GoogleFonts.poppins(),
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  style: GoogleFonts.poppins(),
                  maxLines: 2,
                ),
                const SizedBox(height: 24),
                // Bouton de sauvegarde des modifications
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () async {
                      // Valider le formulaire avant soumission
                      if (!formKey.currentState!.validate()) return;

                      // Préparer les données à envoyer à l'API
                      final data = {
                        'first_name': firstNameCtrl.text.trim(),
                        'last_name': lastNameCtrl.text.trim(),
                        'telephone': telephoneCtrl.text.trim(),
                        'adresse': adresseCtrl.text.trim(),
                      };

                      try {
                        // Appel API pour mettre à jour le profil
                        final updatedUser = await ref
                            .read(patientDatasourceProvider)
                            .updateProfile(data);

                        // Mettre à jour l'utilisateur en mémoire
                        ref.read(authProvider.notifier).updateUser(updatedUser);

                        if (context.mounted) {
                          // Fermer le bottom sheet
                          Navigator.of(context).pop();
                          // Afficher un message de succès
                          Helpers.showSnackBar(
                            context,
                            'Profil mis à jour avec succès',
                          );
                        }
                      } catch (e) {
                        if (context.mounted) {
                          // Afficher un message d'erreur en cas d'échec
                          Helpers.showSnackBar(
                            context,
                            'Erreur lors de la mise à jour du profil',
                            isError: true,
                          );
                        }
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text(
                      'Enregistrer',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Affiche la boîte de dialogue de confirmation de déconnexion
  void _showLogoutDialog(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          'Déconnexion',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
        ),
        content: Text(
          'Êtes-vous sûr de vouloir vous déconnecter ?',
          style: GoogleFonts.poppins(),
        ),
        actions: [
          // Bouton annuler
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Annuler',
              style: GoogleFonts.poppins(color: AppColors.textSecondary),
            ),
          ),
          // Bouton confirmer la déconnexion
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              // Appel au provider pour déconnecter l'utilisateur
              ref.read(authProvider.notifier).logout();
            },
            child: Text(
              'Déconnexion',
              style: GoogleFonts.poppins(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }
}
