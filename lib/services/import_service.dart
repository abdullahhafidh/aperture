import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/domain.dart';
import '../models/api.dart';
import '../models/domain_api_map.dart';
import '../services/database_service.dart';
import 'dart:convert';

class ImportService {
  final DatabaseService _databaseService = DatabaseService();

  Future<ImportResult> importFromExcel(List<int> bytes) async {
    try {
      final excel = Excel.decodeBytes(bytes);
      
      int domainsImported = 0;
      int apisImported = 0;
      int mappingsImported = 0;
      final errors = <String>[];

      // Import Domains
      if (excel.tables.containsKey('Domains')) {
        final domainsSheet = excel.tables['Domains']!;
        domainsImported = await _importDomains(domainsSheet, errors);
      } else {
        errors.add('Domains sheet not found');
      }

      // Import APIs
      if (excel.tables.containsKey('APIs')) {
        final apisSheet = excel.tables['APIs']!;
        apisImported = await _importApis(apisSheet, errors);
      } else {
        errors.add('APIs sheet not found');
      }

      // Import Mappings
      if (excel.tables.containsKey('Domain-API Mappings')) {
        final mappingsSheet = excel.tables['Domain-API Mappings']!;
        mappingsImported = await _importMappings(mappingsSheet, errors);
      } else {
        errors.add('Domain-API Mappings sheet not found');
      }

      return ImportResult(
        domainsImported: domainsImported,
        apisImported: apisImported,
        mappingsImported: mappingsImported,
        errors: errors,
      );
    } catch (e) {
      return ImportResult(
        domainsImported: 0,
        apisImported: 0,
        mappingsImported: 0,
        errors: ['Error reading Excel file: ${e.toString()}'],
      );
    }
  }

  Future<int> _importDomains(Sheet sheet, List<String> errors) async {
    int imported = 0;
    
    // Skip header row (row 0)
    for (var row in sheet.rows.skip(1)) {
      try {
        if (row.isEmpty || row[1] == null) continue; // Skip empty rows
        
        final domainName = row[1]?.value?.toString() ?? '';
        if (domainName.isEmpty) continue;

        final createdAtStr = row[2]?.value?.toString() ?? '';
        final createdAt = createdAtStr.isNotEmpty
            ? DateTime.tryParse(createdAtStr) ?? DateTime.now()
            : DateTime.now();

        final domain = Domain(
          domain: domainName,
          createdAt: createdAt,
        );

        await _databaseService.insertDomain(domain);
        imported++;
      } catch (e) {
        errors.add('Error importing domain at row ${sheet.rows.indexOf(row) + 1}: ${e.toString()}');
      }
    }

    return imported;
  }

  Future<int> _importApis(Sheet sheet, List<String> errors) async {
    int imported = 0;
    
    // Skip header row (row 0)
    for (var row in sheet.rows.skip(1)) {
      try {
        if (row.isEmpty || row[1] == null) continue; // Skip empty rows
        
        final apiName = row[1]?.value?.toString() ?? '';
        if (apiName.isEmpty) continue;

        final apiEndpoint = row[2]?.value?.toString() ?? '';
        final method = row[3]?.value?.toString() ?? 'GET';
        final authType = row[4]?.value?.toString();
        final authKey = row[5]?.value?.toString();
        final headers = row[6]?.value?.toString() ?? '{}';
        final bodyTemplate = row[7]?.value?.toString();
        
        final createdAtStr = row[8]?.value?.toString() ?? '';
        final createdAt = createdAtStr.isNotEmpty
            ? DateTime.tryParse(createdAtStr) ?? DateTime.now()
            : DateTime.now();

        // Validate headers JSON
        try {
          jsonDecode(headers);
        } catch (e) {
          errors.add('Invalid headers JSON for API "$apiName": ${e.toString()}');
          continue;
        }

        // Validate body JSON if present
        if (bodyTemplate != null && bodyTemplate.isNotEmpty) {
          try {
            jsonDecode(bodyTemplate);
          } catch (e) {
            errors.add('Invalid body template JSON for API "$apiName": ${e.toString()}');
            continue;
          }
        }

        final api = Api(
          apiName: apiName,
          apiEndpoint: apiEndpoint,
          method: method,
          authType: authType?.isEmpty ?? true ? null : authType,
          authKey: authKey?.isEmpty ?? true ? null : authKey,
          headers: headers,
          bodyTemplate: bodyTemplate?.isEmpty ?? true ? null : bodyTemplate,
          createdAt: createdAt,
        );

        await _databaseService.insertApi(api);
        imported++;
      } catch (e) {
        errors.add('Error importing API at row ${sheet.rows.indexOf(row) + 1}: ${e.toString()}');
      }
    }

    return imported;
  }

  Future<int> _importMappings(Sheet sheet, List<String> errors) async {
    int imported = 0;
    
    // Skip header row (row 0)
    for (var row in sheet.rows.skip(1)) {
      try {
        if (row.isEmpty || row[1] == null || row[2] == null) continue;
        
        final domainIdStr = row[1]?.value?.toString() ?? '';
        final apiIdStr = row[2]?.value?.toString() ?? '';
        
        if (domainIdStr.isEmpty || apiIdStr.isEmpty) continue;

        final domainId = int.tryParse(domainIdStr);
        final apiId = int.tryParse(apiIdStr);

        if (domainId == null || apiId == null) {
          errors.add('Invalid domain ID or API ID at row ${sheet.rows.indexOf(row) + 1}');
          continue;
        }

        // Verify domain and API exist
        final domain = await _databaseService.getDomainById(domainId);
        final api = await _databaseService.getApiById(apiId);

        if (domain == null) {
          errors.add('Domain with ID $domainId not found at row ${sheet.rows.indexOf(row) + 1}');
          continue;
        }

        if (api == null) {
          errors.add('API with ID $apiId not found at row ${sheet.rows.indexOf(row) + 1}');
          continue;
        }

        final createdAtStr = row[3]?.value?.toString() ?? '';
        final createdAt = createdAtStr.isNotEmpty
            ? DateTime.tryParse(createdAtStr) ?? DateTime.now()
            : DateTime.now();

        final mapping = DomainApiMap(
          domainId: domainId,
          apiId: apiId,
          createdAt: createdAt,
        );

        await _databaseService.insertDomainApiMap(mapping);
        imported++;
      } catch (e) {
        errors.add('Error importing mapping at row ${sheet.rows.indexOf(row) + 1}: ${e.toString()}');
      }
    }

    return imported;
  }
}

class ImportResult {
  final int domainsImported;
  final int apisImported;
  final int mappingsImported;
  final List<String> errors;

  ImportResult({
    required this.domainsImported,
    required this.apisImported,
    required this.mappingsImported,
    required this.errors,
  });

  bool get hasErrors => errors.isNotEmpty;
  bool get isSuccess => !hasErrors && (domainsImported > 0 || apisImported > 0 || mappingsImported > 0);
}

