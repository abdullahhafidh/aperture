import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../models/domain.dart';
import '../models/api.dart';
import '../models/domain_api_map.dart';
import '../models/api_call_history.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;
  SharedPreferences? _prefs;

  Future<Database?> get database async {
    if (kIsWeb) return null;
    if (_database != null) return _database!;
    _database = await initDatabase();
    return _database!;
  }

  Future<SharedPreferences> get prefs async {
    if (_prefs != null) return _prefs!;
    _prefs = await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<Database> initDatabase() async {
    if (kIsWeb) {
      throw UnsupportedError('SQLite not supported on web');
    }
    String path = join(await getDatabasesPath(), 'aperture.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Create domains table
    await db.execute('''
      CREATE TABLE domains (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        domain VARCHAR(255) NOT NULL,
        created_at TIMESTAMP NOT NULL
      )
    ''');

    // Create apis table
    await db.execute('''
      CREATE TABLE apis (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        api_name VARCHAR(255) NOT NULL,
        api_endpoint VARCHAR(255) NOT NULL,
        method VARCHAR(10) NOT NULL,
        auth_type VARCHAR(50),
        auth_key VARCHAR(255),
        headers TEXT NOT NULL,
        body_template TEXT,
        created_at TIMESTAMP NOT NULL
      )
    ''');

    // Create domain_api_map table
    await db.execute('''
      CREATE TABLE domain_api_map (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        domain_id INTEGER NOT NULL,
        api_id INTEGER NOT NULL,
        created_at TIMESTAMP NOT NULL,
        FOREIGN KEY (domain_id) REFERENCES domains(id) ON DELETE CASCADE,
        FOREIGN KEY (api_id) REFERENCES apis(id) ON DELETE CASCADE
      )
    ''');

    // Create api_call_history table
    await db.execute('''
      CREATE TABLE api_call_history (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        api_id INTEGER NOT NULL,
        api_name VARCHAR(255) NOT NULL,
        endpoint VARCHAR(255) NOT NULL,
        method VARCHAR(10) NOT NULL,
        request_headers TEXT NOT NULL,
        request_body TEXT,
        status_code INTEGER NOT NULL,
        response_headers TEXT NOT NULL,
        response_body TEXT NOT NULL,
        is_success INTEGER NOT NULL,
        error_message TEXT,
        created_at TIMESTAMP NOT NULL,
        duration_ms INTEGER,
        FOREIGN KEY (api_id) REFERENCES apis(id) ON DELETE CASCADE
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Add api_call_history table
      await db.execute('''
        CREATE TABLE IF NOT EXISTS api_call_history (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          api_id INTEGER NOT NULL,
          api_name VARCHAR(255) NOT NULL,
          endpoint VARCHAR(255) NOT NULL,
          method VARCHAR(10) NOT NULL,
          request_headers TEXT NOT NULL,
          request_body TEXT,
          status_code INTEGER NOT NULL,
          response_headers TEXT NOT NULL,
          response_body TEXT NOT NULL,
          is_success INTEGER NOT NULL,
          error_message TEXT,
          created_at TIMESTAMP NOT NULL,
          duration_ms INTEGER,
          FOREIGN KEY (api_id) REFERENCES apis(id) ON DELETE CASCADE
        )
      ''');
    }
  }

  // Domain operations
  Future<int> insertDomain(Domain domain) async {
    if (kIsWeb) {
      return await _insertDomainWeb(domain);
    }
    final db = await database;
    return await db!.insert('domains', domain.toMap());
  }

  Future<int> _insertDomainWeb(Domain domain) async {
    final prefs = await this.prefs;
    final domainsJson = prefs.getStringList('domains') ?? [];
    final id = domainsJson.length + 1;
    final domainWithId = domain.copyWith(id: id);
    domainsJson.add(jsonEncode(domainWithId.toMap()));
    await prefs.setStringList('domains', domainsJson);
    return id;
  }

  Future<List<Domain>> getAllDomains() async {
    if (kIsWeb) {
      return await _getAllDomainsWeb();
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.query('domains');
    return List.generate(maps.length, (i) => Domain.fromMap(maps[i]));
  }

  Future<List<Domain>> _getAllDomainsWeb() async {
    final prefs = await this.prefs;
    final domainsJson = prefs.getStringList('domains') ?? [];
    return domainsJson.map((json) => Domain.fromMap(jsonDecode(json))).toList();
  }

  Future<Domain?> getDomainById(int id) async {
    if (kIsWeb) {
      final domains = await _getAllDomainsWeb();
      try {
        return domains.firstWhere((d) => d.id == id);
      } catch (e) {
        return null;
      }
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.query(
      'domains',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Domain.fromMap(maps.first);
  }

  Future<int> updateDomain(Domain domain) async {
    if (kIsWeb) {
      return await _updateDomainWeb(domain);
    }
    final db = await database;
    return await db!.update(
      'domains',
      domain.toMap(),
      where: 'id = ?',
      whereArgs: [domain.id],
    );
  }

  Future<int> _updateDomainWeb(Domain domain) async {
    final prefs = await this.prefs;
    final domainsJson = prefs.getStringList('domains') ?? [];
    final index = domainsJson.indexWhere((json) {
      final d = Domain.fromMap(jsonDecode(json));
      return d.id == domain.id;
    });
    if (index == -1) return 0;
    domainsJson[index] = jsonEncode(domain.toMap());
    await prefs.setStringList('domains', domainsJson);
    return 1;
  }

  Future<int> getApiCountForDomain(int domainId) async {
    if (kIsWeb) {
      return await _getApiCountForDomainWeb(domainId);
    }
    final db = await database;
    final List<Map<String, dynamic>> result = await db!.rawQuery(
      'SELECT COUNT(*) as count FROM domain_api_map WHERE domain_id = ?',
      [domainId],
    );
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<int> _getApiCountForDomainWeb(int domainId) async {
    final prefs = await this.prefs;
    final mappingsJson = prefs.getStringList('domain_api_map') ?? [];
    return mappingsJson
        .map((json) => DomainApiMap.fromMap(jsonDecode(json)))
        .where((map) => map.domainId == domainId)
        .length;
  }

  Future<int> deleteDomain(int id) async {
    if (kIsWeb) {
      return await _deleteDomainWeb(id);
    }
    final db = await database;
    return await db!.delete(
      'domains',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> _deleteDomainWeb(int id) async {
    final prefs = await this.prefs;
    final domainsJson = prefs.getStringList('domains') ?? [];
    domainsJson.removeWhere((json) {
      final d = Domain.fromMap(jsonDecode(json));
      return d.id == id;
    });
    await prefs.setStringList('domains', domainsJson);
    return 1;
  }

  // API operations
  Future<int> insertApi(Api api) async {
    if (kIsWeb) {
      return await _insertApiWeb(api);
    }
    final db = await database;
    return await db!.insert('apis', api.toMap());
  }

  Future<int> _insertApiWeb(Api api) async {
    final prefs = await this.prefs;
    final apisJson = prefs.getStringList('apis') ?? [];
    final id = apisJson.length + 1;
    final apiWithId = api.copyWith(id: id);
    apisJson.add(jsonEncode(apiWithId.toMap()));
    await prefs.setStringList('apis', apisJson);
    return id;
  }

  Future<List<Api>> getAllApis() async {
    if (kIsWeb) {
      return await _getAllApisWeb();
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.query('apis');
    return List.generate(maps.length, (i) => Api.fromMap(maps[i]));
  }

  Future<List<Api>> _getAllApisWeb() async {
    final prefs = await this.prefs;
    final apisJson = prefs.getStringList('apis') ?? [];
    return apisJson.map((json) => Api.fromMap(jsonDecode(json))).toList();
  }

  Future<Api?> getApiById(int id) async {
    if (kIsWeb) {
      final apis = await _getAllApisWeb();
      try {
        return apis.firstWhere((a) => a.id == id);
      } catch (e) {
        return null;
      }
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.query(
      'apis',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Api.fromMap(maps.first);
  }

  Future<int> updateApi(Api api) async {
    if (kIsWeb) {
      return await _updateApiWeb(api);
    }
    final db = await database;
    return await db!.update(
      'apis',
      api.toMap(),
      where: 'id = ?',
      whereArgs: [api.id],
    );
  }

  Future<int> _updateApiWeb(Api api) async {
    final prefs = await this.prefs;
    final apisJson = prefs.getStringList('apis') ?? [];
    final index = apisJson.indexWhere((json) {
      final a = Api.fromMap(jsonDecode(json));
      return a.id == api.id;
    });
    if (index == -1) return 0;
    apisJson[index] = jsonEncode(api.toMap());
    await prefs.setStringList('apis', apisJson);
    return 1;
  }

  Future<int> deleteApi(int id) async {
    if (kIsWeb) {
      return await _deleteApiWeb(id);
    }
    final db = await database;
    return await db!.delete(
      'apis',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> _deleteApiWeb(int id) async {
    final prefs = await this.prefs;
    final apisJson = prefs.getStringList('apis') ?? [];
    apisJson.removeWhere((json) {
      final a = Api.fromMap(jsonDecode(json));
      return a.id == id;
    });
    await prefs.setStringList('apis', apisJson);
    return 1;
  }

  Future<List<Api>> getApisByDomainId(int domainId) async {
    if (kIsWeb) {
      return await _getApisByDomainIdWeb(domainId);
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.rawQuery('''
      SELECT a.* FROM apis a
      INNER JOIN domain_api_map dam ON a.id = dam.api_id
      WHERE dam.domain_id = ?
    ''', [domainId]);
    return List.generate(maps.length, (i) => Api.fromMap(maps[i]));
  }

  Future<List<Api>> _getApisByDomainIdWeb(int domainId) async {
    final prefs = await this.prefs;
    final mappingsJson = prefs.getStringList('domain_api_map') ?? [];
    final apiIds = mappingsJson
        .map((json) => DomainApiMap.fromMap(jsonDecode(json)))
        .where((map) => map.domainId == domainId)
        .map((map) => map.apiId)
        .toList();
    
    final apis = await _getAllApisWeb();
    return apis.where((api) => apiIds.contains(api.id)).toList();
  }

  // Domain-API mapping operations
  Future<int> insertDomainApiMap(DomainApiMap map) async {
    if (kIsWeb) {
      return await _insertDomainApiMapWeb(map);
    }
    final db = await database;
    return await db!.insert('domain_api_map', map.toMap());
  }

  Future<int> _insertDomainApiMapWeb(DomainApiMap map) async {
    final prefs = await this.prefs;
    final mappingsJson = prefs.getStringList('domain_api_map') ?? [];
    final id = mappingsJson.length + 1;
    final mapWithId = DomainApiMap(
      id: id,
      domainId: map.domainId,
      apiId: map.apiId,
      createdAt: map.createdAt,
    );
    mappingsJson.add(jsonEncode(mapWithId.toMap()));
    await prefs.setStringList('domain_api_map', mappingsJson);
    return id;
  }

  Future<List<DomainApiMap>> getMappingsByDomainId(int domainId) async {
    if (kIsWeb) {
      final prefs = await this.prefs;
      final mappingsJson = prefs.getStringList('domain_api_map') ?? [];
      return mappingsJson
          .map((json) => DomainApiMap.fromMap(jsonDecode(json)))
          .where((map) => map.domainId == domainId)
          .toList();
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.query(
      'domain_api_map',
      where: 'domain_id = ?',
      whereArgs: [domainId],
    );
    return List.generate(maps.length, (i) => DomainApiMap.fromMap(maps[i]));
  }

  Future<int> deleteDomainApiMap(int domainId, int apiId) async {
    if (kIsWeb) {
      final prefs = await this.prefs;
      final mappingsJson = prefs.getStringList('domain_api_map') ?? [];
      final initialLength = mappingsJson.length;
      mappingsJson.removeWhere((json) {
        final map = DomainApiMap.fromMap(jsonDecode(json));
        return map.domainId == domainId && map.apiId == apiId;
      });
      await prefs.setStringList('domain_api_map', mappingsJson);
      return initialLength - mappingsJson.length;
    }
    final db = await database;
    return await db!.delete(
      'domain_api_map',
      where: 'domain_id = ? AND api_id = ?',
      whereArgs: [domainId, apiId],
    );
  }

  // API Call History operations
  Future<int> insertApiCallHistory(ApiCallHistory history) async {
    if (kIsWeb) {
      return await _insertApiCallHistoryWeb(history);
    }
    final db = await database;
    return await db!.insert('api_call_history', history.toMap());
  }

  Future<int> _insertApiCallHistoryWeb(ApiCallHistory history) async {
    final prefs = await this.prefs;
    final historyJson = prefs.getStringList('api_call_history') ?? [];
    final id = historyJson.length + 1;
    final historyWithId = ApiCallHistory(
      id: id,
      apiId: history.apiId,
      apiName: history.apiName,
      endpoint: history.endpoint,
      method: history.method,
      requestHeaders: history.requestHeaders,
      requestBody: history.requestBody,
      statusCode: history.statusCode,
      responseHeaders: history.responseHeaders,
      responseBody: history.responseBody,
      isSuccess: history.isSuccess,
      errorMessage: history.errorMessage,
      createdAt: history.createdAt,
      durationMs: history.durationMs,
    );
    historyJson.add(jsonEncode(historyWithId.toMap()));
    await prefs.setStringList('api_call_history', historyJson);
    return id;
  }

  Future<List<ApiCallHistory>> getAllApiCallHistory() async {
    if (kIsWeb) {
      return await _getAllApiCallHistoryWeb();
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.query(
      'api_call_history',
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => ApiCallHistory.fromMap(maps[i]));
  }

  Future<List<ApiCallHistory>> _getAllApiCallHistoryWeb() async {
    final prefs = await this.prefs;
    final historyJson = prefs.getStringList('api_call_history') ?? [];
    final history = historyJson
        .map((json) => ApiCallHistory.fromMap(jsonDecode(json)))
        .toList();
    history.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return history;
  }

  Future<List<ApiCallHistory>> getApiCallHistoryByApiId(int apiId) async {
    if (kIsWeb) {
      final allHistory = await _getAllApiCallHistoryWeb();
      return allHistory.where((h) => h.apiId == apiId).toList();
    }
    final db = await database;
    final List<Map<String, dynamic>> maps = await db!.query(
      'api_call_history',
      where: 'api_id = ?',
      whereArgs: [apiId],
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => ApiCallHistory.fromMap(maps[i]));
  }

  Future<int> deleteApiCallHistory(int id) async {
    if (kIsWeb) {
      return await _deleteApiCallHistoryWeb(id);
    }
    final db = await database;
    return await db!.delete(
      'api_call_history',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> _deleteApiCallHistoryWeb(int id) async {
    final prefs = await this.prefs;
    final historyJson = prefs.getStringList('api_call_history') ?? [];
    final initialLength = historyJson.length;
    historyJson.removeWhere((json) {
      final history = ApiCallHistory.fromMap(jsonDecode(json));
      return history.id == id;
    });
    await prefs.setStringList('api_call_history', historyJson);
    return initialLength - historyJson.length;
  }

  Future<int> deleteAllApiCallHistory() async {
    if (kIsWeb) {
      final prefs = await this.prefs;
      await prefs.remove('api_call_history');
      return 1;
    }
    final db = await database;
    return await db!.delete('api_call_history');
  }

  Future<void> close() async {
    if (kIsWeb) return;
    final db = await database;
    await db?.close();
  }
}

