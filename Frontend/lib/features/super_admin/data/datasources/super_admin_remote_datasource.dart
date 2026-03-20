import 'package:dio/dio.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/network/dio_client.dart';
import '../models/dashboard_stats_model.dart';
import '../models/hopital_model.dart';
import '../models/service_model.dart';

class SuperAdminRemoteDatasource {
  final DioClient _client;

  SuperAdminRemoteDatasource(this._client);

  /// Récupérer les statistiques du dashboard
  Future<DashboardStatsModel> getDashboardStats() async {
    try {
      final responses = await Future.wait([
        _client.get(ApiConstants.hopitaux),
        _client.get(ApiConstants.patients),
        _client.get(ApiConstants.medecins),
        _client.get(ApiConstants.rendezvous),
      ]);

      return DashboardStatsModel(
        totalHopitaux: responses[0].data['count'] as int? ?? 0,
        totalPatients: responses[1].data['count'] as int? ?? 0,
        totalMedecins: responses[2].data['count'] as int? ?? 0,
        totalRendezvous: responses[3].data['count'] as int? ?? 0,
        rdvAujourdhui: 0,
        rdvSemaine: 0,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Récupérer la liste des hôpitaux
  Future<List<HopitalModel>> getHopitaux({String? search}) async {
    try {
      final queryParams = <String, dynamic>{};
      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }

      final response = await _client.get(
        ApiConstants.hopitaux,
        queryParameters: queryParams.isNotEmpty ? queryParams : null,
      );

      final results = response.data['results'] as List<dynamic>;
      return results
          .map((e) => HopitalModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Créer un hôpital
  Future<HopitalModel> createHopital(Map<String, dynamic> data) async {
    try {
      final response = await _client.post(ApiConstants.hopitaux, data: data);
      return HopitalModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Mettre à jour un hôpital
  Future<HopitalModel> updateHopital(
    int id,
    Map<String, dynamic> data,
  ) async {
    try {
      final response = await _client.patch(
        '${ApiConstants.hopitaux}$id/',
        data: data,
      );
      return HopitalModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Activer/Désactiver un hôpital
  Future<void> toggleHopitalStatus(int id, bool isActive) async {
    try {
      await _client.patch(
        '${ApiConstants.hopitaux}$id/',
        data: {'is_active': isActive},
      );
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Créer un admin hôpital
  Future<void> createAdminHopital(Map<String, dynamic> data) async {
    try {
      await _client.post(ApiConstants.adminHopitaux, data: data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Récupérer la liste des admins hôpitaux
  Future<List<Map<String, dynamic>>> getAdminHopitaux() async {
    try {
      final response = await _client.get(ApiConstants.adminHopitaux);
      final results = response.data['results'] as List<dynamic>;
      return results.cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Récupérer la liste des services
  Future<List<ServiceModel>> getServices() async {
    try {
      final response = await _client.get(ApiConstants.services);
      final results = response.data['results'] as List<dynamic>;
      return results
          .map((e) => ServiceModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Créer un service
  Future<ServiceModel> createService(Map<String, dynamic> data) async {
    try {
      final response = await _client.post(ApiConstants.services, data: data);
      return ServiceModel.fromJson(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Supprimer un service
  Future<void> deleteService(int id) async {
    try {
      await _client.delete('${ApiConstants.services}$id/');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
