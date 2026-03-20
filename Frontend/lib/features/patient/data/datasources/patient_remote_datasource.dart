import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/data/models/user_model.dart';
import '../models/creneau_model.dart';
import '../models/hopital_search_model.dart';
import '../models/medecin_search_model.dart';
import '../models/rendezvous_model.dart';
import '../models/resultat_model.dart';

class PatientRemoteDatasource {
  final DioClient _client;

  PatientRemoteDatasource(this._client);

  /// Récupérer la liste des rendez-vous du patient connecté
  Future<List<RendezVousModel>> getRendezvous({String? statut}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (statut != null && statut.isNotEmpty) {
        queryParams['statut'] = statut;
      }

      final response = await _client.get(
        ApiConstants.rendezvous,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final results = response.data['results'] as List<dynamic>;
      return results
          .map((e) => RendezVousModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Créer un nouveau rendez-vous
  Future<RendezVousModel> createRendezvous(Map<String, dynamic> data) async {
    try {
      final response = await _client.post(ApiConstants.rendezvous, data: data);
      return RendezVousModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Annuler un rendez-vous existant
  Future<void> annulerRendezvous(int id, String commentaire) async {
    try {
      await _client.post(
        '${ApiConstants.rendezvous}$id/annuler/',
        data: {'commentaire': commentaire},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Récupérer la liste des résultats médicaux du patient
  Future<List<ResultatModel>> getResultats() async {
    try {
      final response = await _client.get(ApiConstants.resultats);
      final results = response.data['results'] as List<dynamic>;
      return results
          .map((e) => ResultatModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Rechercher des hôpitaux par nom
  Future<List<HopitalSearchModel>> searchHopitaux({String? query}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (query != null && query.isNotEmpty) {
        queryParams['search'] = query;
      }

      final response = await _client.get(
        ApiConstants.hopitaux,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final results = response.data['results'] as List<dynamic>;
      return results
          .map((e) => HopitalSearchModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Rechercher des médecins par nom ou par hôpital
  Future<List<MedecinSearchModel>> searchMedecins({
    String? query,
    int? hopitalId,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (query != null && query.isNotEmpty) {
        queryParams['search'] = query;
      }
      if (hopitalId != null) {
        queryParams['hopital'] = hopitalId;
      }

      final response = await _client.get(
        ApiConstants.medecins,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final results = response.data['results'] as List<dynamic>;
      return results
          .map((e) => MedecinSearchModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Récupérer les créneaux disponibles d'un médecin sur une période donnée
  Future<List<CreneauModel>> getCreneaux(
    int medecinId,
    String dateDebut,
    String dateFin,
  ) async {
    try {
      final response = await _client.get(
        '${ApiConstants.medecins}$medecinId/creneaux/',
        queryParameters: {
          'date_debut': dateDebut,
          'date_fin': dateFin,
        },
      );

      final results = response.data as List<dynamic>;
      return results
          .map((e) => CreneauModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Mettre à jour le profil du patient connecté
  Future<UserModel> updateProfile(Map<String, dynamic> data) async {
    try {
      final response = await _client.patch(ApiConstants.userMe, data: data);
      return UserModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
