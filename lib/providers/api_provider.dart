import 'package:flutter/foundation.dart';
import '../models/api.dart';
import '../models/domain_api_map.dart';
import '../services/database_service.dart';

class ApiProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  List<Api> _apis = [];
  bool _isLoading = false;

  List<Api> get apis => _apis;
  bool get isLoading => _isLoading;

  Future<List<Api>> loadApis() async {
    _isLoading = true;
    notifyListeners();

    try {
      _apis = await _databaseService.getAllApis();
      return _apis;
    } catch (e) {
      debugPrint('Error loading APIs: $e');
      return [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadApisByDomain(int domainId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _apis = await _databaseService.getApisByDomainId(domainId);
    } catch (e) {
      debugPrint('Error loading APIs by domain: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addApi(Api api) async {
    try {
      await _databaseService.insertApi(api);
      await loadApis();
    } catch (e) {
      debugPrint('Error adding API: $e');
      rethrow;
    }
  }

  Future<void> updateApi(Api api) async {
    try {
      await _databaseService.updateApi(api);
      await loadApis();
    } catch (e) {
      debugPrint('Error updating API: $e');
      rethrow;
    }
  }

  Future<void> deleteApi(int id) async {
    try {
      await _databaseService.deleteApi(id);
      await loadApis();
    } catch (e) {
      debugPrint('Error deleting API: $e');
      rethrow;
    }
  }

  Future<void> mapApiToDomain(int domainId, int apiId) async {
    try {
      final map = DomainApiMap(
        domainId: domainId,
        apiId: apiId,
        createdAt: DateTime.now(),
      );
      await _databaseService.insertDomainApiMap(map);
    } catch (e) {
      debugPrint('Error mapping API to domain: $e');
      rethrow;
    }
  }
}

