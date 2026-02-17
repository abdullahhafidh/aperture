import 'package:flutter/foundation.dart';
import '../models/domain.dart';
import '../services/database_service.dart';

class DomainProvider with ChangeNotifier {
  final DatabaseService _databaseService = DatabaseService();
  List<Domain> _domains = [];
  Map<int, int> _apiCounts = {};
  bool _isLoading = false;

  List<Domain> get domains => _domains;
  bool get isLoading => _isLoading;
  Map<int, int> get apiCounts => _apiCounts;

  Future<void> loadDomains() async {
    _isLoading = true;
    notifyListeners();

    try {
      _domains = await _databaseService.getAllDomains();
      await _loadApiCounts();
    } catch (e) {
      debugPrint('Error loading domains: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadApiCounts() async {
    for (var domain in _domains) {
      if (domain.id != null) {
        final count = await _databaseService.getApiCountForDomain(domain.id!);
        _apiCounts[domain.id!] = count;
      }
    }
  }

  Future<void> addDomain(String domain) async {
    try {
      final newDomain = Domain(
        domain: domain,
        createdAt: DateTime.now(),
      );
      await _databaseService.insertDomain(newDomain);
      await loadDomains();
    } catch (e) {
      debugPrint('Error adding domain: $e');
      rethrow;
    }
  }

  Future<void> updateDomain(Domain domain) async {
    try {
      await _databaseService.updateDomain(domain);
      await loadDomains();
    } catch (e) {
      debugPrint('Error updating domain: $e');
      rethrow;
    }
  }

  Future<void> deleteDomain(int id) async {
    try {
      await _databaseService.deleteDomain(id);
      await loadDomains();
    } catch (e) {
      debugPrint('Error deleting domain: $e');
      rethrow;
    }
  }
}

