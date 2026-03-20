import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../data/datasources/super_admin_remote_datasource.dart';
import '../../data/models/dashboard_stats_model.dart';
import '../../data/models/hopital_model.dart';
import '../../data/models/service_model.dart';

// Datasource provider
final superAdminDatasourceProvider = Provider<SuperAdminRemoteDatasource>((ref) {
  final client = ref.read(dioClientProvider);
  return SuperAdminRemoteDatasource(client);
});

// ─── Dashboard Stats ────────────────────────────────────────────────────────

final dashboardStatsProvider =
    AsyncNotifierProvider<DashboardStatsNotifier, DashboardStatsModel>(
  DashboardStatsNotifier.new,
);

class DashboardStatsNotifier extends AsyncNotifier<DashboardStatsModel> {
  @override
  Future<DashboardStatsModel> build() async {
    final datasource = ref.read(superAdminDatasourceProvider);
    return await datasource.getDashboardStats();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(superAdminDatasourceProvider);
      return await datasource.getDashboardStats();
    });
  }
}

// ─── Hôpitaux ───────────────────────────────────────────────────────────────

final hopitauxProvider =
    AsyncNotifierProvider<HopitauxNotifier, List<HopitalModel>>(
  HopitauxNotifier.new,
);

class HopitauxNotifier extends AsyncNotifier<List<HopitalModel>> {
  @override
  Future<List<HopitalModel>> build() async {
    final datasource = ref.read(superAdminDatasourceProvider);
    return await datasource.getHopitaux();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(superAdminDatasourceProvider);
      return await datasource.getHopitaux();
    });
  }

  Future<void> search(String query) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(superAdminDatasourceProvider);
      return await datasource.getHopitaux(search: query);
    });
  }

  Future<bool> createHopital(Map<String, dynamic> data) async {
    try {
      final datasource = ref.read(superAdminDatasourceProvider);
      await datasource.createHopital(data);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> updateHopital(int id, Map<String, dynamic> data) async {
    try {
      final datasource = ref.read(superAdminDatasourceProvider);
      await datasource.updateHopital(id, data);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> toggleStatus(int id, bool isActive) async {
    try {
      final datasource = ref.read(superAdminDatasourceProvider);
      await datasource.toggleHopitalStatus(id, isActive);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }
}

// ─── Services ───────────────────────────────────────────────────────────────

final servicesProvider =
    AsyncNotifierProvider<ServicesNotifier, List<ServiceModel>>(
  ServicesNotifier.new,
);

class ServicesNotifier extends AsyncNotifier<List<ServiceModel>> {
  @override
  Future<List<ServiceModel>> build() async {
    final datasource = ref.read(superAdminDatasourceProvider);
    return await datasource.getServices();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(superAdminDatasourceProvider);
      return await datasource.getServices();
    });
  }

  Future<bool> createService(Map<String, dynamic> data) async {
    try {
      final datasource = ref.read(superAdminDatasourceProvider);
      await datasource.createService(data);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> deleteService(int id) async {
    try {
      final datasource = ref.read(superAdminDatasourceProvider);
      await datasource.deleteService(id);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }
}

// ─── Admin Hôpitaux ─────────────────────────────────────────────────────────

final adminHopitauxProvider =
    AsyncNotifierProvider<AdminHopitauxNotifier, List<Map<String, dynamic>>>(
  AdminHopitauxNotifier.new,
);

class AdminHopitauxNotifier extends AsyncNotifier<List<Map<String, dynamic>>> {
  @override
  Future<List<Map<String, dynamic>>> build() async {
    final datasource = ref.read(superAdminDatasourceProvider);
    return await datasource.getAdminHopitaux();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final datasource = ref.read(superAdminDatasourceProvider);
      return await datasource.getAdminHopitaux();
    });
  }

  Future<bool> createAdminHopital(Map<String, dynamic> data) async {
    try {
      final datasource = ref.read(superAdminDatasourceProvider);
      await datasource.createAdminHopital(data);
      await refresh();
      return true;
    } catch (_) {
      return false;
    }
  }
}
