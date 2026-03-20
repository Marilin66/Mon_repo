import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/patient_remote_datasource.dart';
import '../../data/models/rendezvous_model.dart';
import '../../data/models/resultat_model.dart';
import '../../data/models/hopital_search_model.dart';
import '../../data/models/medecin_search_model.dart';
import '../../data/models/creneau_model.dart';

// Provider de la datasource patient
final patientDatasourceProvider = Provider<PatientRemoteDatasource>((ref) {
  final client = ref.read(dioClientProvider);
  return PatientRemoteDatasource(client);
});

// ─── Rendez-vous du patient ─────────────────────────────────────────────────

/// Gestion des rendez-vous du patient connecté
final patientRendezvousProvider =
    AsyncNotifierProvider<PatientRendezvousNotifier, List<RendezVousModel>>(
  PatientRendezvousNotifier.new,
);

class PatientRendezvousNotifier extends AsyncNotifier<List<RendezVousModel>> {
  @override
  Future<List<RendezVousModel>> build() async {
    final datasource = ref.read(patientDatasourceProvider);
    return await datasource.getRendezvous();
  }

  /// Rafraîchir la liste des rendez-vous
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(patientDatasourceProvider);
      return await datasource.getRendezvous();
    });
  }

  /// Filtrer les rendez-vous par statut (ex: 'confirme', 'en_attente', 'annule')
  Future<void> filterByStatut(String? statut) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(patientDatasourceProvider);
      return await datasource.getRendezvous(statut: statut);
    });
  }

  /// Créer un nouveau rendez-vous et rafraîchir la liste
  Future<bool> createRendezvous(Map<String, dynamic> data) async {
    try {
      final datasource = ref.read(patientDatasourceProvider);
      await datasource.createRendezvous(data);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Annuler un rendez-vous existant et rafraîchir la liste
  Future<bool> annulerRendezvous(int id, String commentaire) async {
    try {
      final datasource = ref.read(patientDatasourceProvider);
      await datasource.annulerRendezvous(id, commentaire);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }
}

// ─── Résultats médicaux ─────────────────────────────────────────────────────

/// Gestion des résultats médicaux du patient connecté
final patientResultatsProvider =
    AsyncNotifierProvider<PatientResultatsNotifier, List<ResultatModel>>(
  PatientResultatsNotifier.new,
);

class PatientResultatsNotifier extends AsyncNotifier<List<ResultatModel>> {
  @override
  Future<List<ResultatModel>> build() async {
    final datasource = ref.read(patientDatasourceProvider);
    return await datasource.getResultats();
  }

  /// Rafraîchir la liste des résultats médicaux
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(patientDatasourceProvider);
      return await datasource.getResultats();
    });
  }
}

// ─── Recherche d'hôpitaux ───────────────────────────────────────────────────

/// Recherche et liste des hôpitaux disponibles
final hopitauxSearchProvider =
    AsyncNotifierProvider<HopitauxSearchNotifier, List<HopitalSearchModel>>(
  HopitauxSearchNotifier.new,
);

class HopitauxSearchNotifier extends AsyncNotifier<List<HopitalSearchModel>> {
  @override
  Future<List<HopitalSearchModel>> build() async {
    final datasource = ref.read(patientDatasourceProvider);
    return await datasource.searchHopitaux();
  }

  /// Rafraîchir la liste des hôpitaux
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(patientDatasourceProvider);
      return await datasource.searchHopitaux();
    });
  }

  /// Rechercher des hôpitaux par nom
  Future<void> search(String query) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(patientDatasourceProvider);
      return await datasource.searchHopitaux(query: query);
    });
  }
}

// ─── Recherche de médecins ──────────────────────────────────────────────────

/// Recherche et liste des médecins disponibles
final medecinsSearchProvider =
    AsyncNotifierProvider<MedecinsSearchNotifier, List<MedecinSearchModel>>(
  MedecinsSearchNotifier.new,
);

class MedecinsSearchNotifier extends AsyncNotifier<List<MedecinSearchModel>> {
  @override
  Future<List<MedecinSearchModel>> build() async {
    final datasource = ref.read(patientDatasourceProvider);
    return await datasource.searchMedecins();
  }

  /// Rafraîchir la liste des médecins
  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(patientDatasourceProvider);
      return await datasource.searchMedecins();
    });
  }

  /// Rechercher des médecins par nom et/ou par hôpital
  Future<void> search({String? query, int? hopitalId}) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(patientDatasourceProvider);
      return await datasource.searchMedecins(
        query: query,
        hopitalId: hopitalId,
      );
    });
  }
}
