import 'dart:convert';
import 'package:flutter/foundation.dart' show debugPrint;
import '../models/api.dart';
import '../models/domain.dart';
import '../models/domain_api_map.dart';
import '../services/database_service.dart';

class OpenApiImportService {
  final DatabaseService _databaseService = DatabaseService();

  Future<OpenApiImportResult> importFromOpenApiSpec(
    Map<String, dynamic> spec,
    String baseUrl,
  ) async {
    try {
      int apisImported = 0;
      final errors = <String>[];
      final importedApis = <Api>[];

      // Get or create domain
      Domain? domain;
      final allDomains = await _databaseService.getAllDomains();
      final existingDomain = allDomains.firstWhere(
        (d) => d.domain == baseUrl,
        orElse: () => Domain(domain: '', createdAt: DateTime.now()),
      );

      if (existingDomain.domain.isEmpty) {
        // Create new domain
        final newDomain = Domain(
          domain: baseUrl,
          createdAt: DateTime.now(),
        );
        await _databaseService.insertDomain(newDomain);
        final domains = await _databaseService.getAllDomains();
        domain = domains.firstWhere((d) => d.domain == baseUrl);
      } else {
        domain = existingDomain;
      }

      if (domain == null || domain.id == null) {
        return OpenApiImportResult(
          apisImported: 0,
          errors: ['Failed to create or find domain'],
        );
      }

      // Parse OpenAPI spec
      final paths = spec['paths'] as Map<String, dynamic>?;
      if (paths == null) {
        return OpenApiImportResult(
          apisImported: 0,
          errors: ['No paths found in OpenAPI spec'],
        );
      }

      // Get servers for base URL
      final servers = spec['servers'] as List<dynamic>?;
      String serverUrl = baseUrl;
      if (servers != null && servers.isNotEmpty) {
        final server = servers[0] as Map<String, dynamic>;
        serverUrl = server['url'] as String? ?? baseUrl;
        // Remove trailing slash
        if (serverUrl.endsWith('/')) {
          serverUrl = serverUrl.substring(0, serverUrl.length - 1);
        }
      }

      // Get security schemes for authentication
      final components = spec['components'] as Map<String, dynamic>?;
      final securitySchemes = components?['securitySchemes'] as Map<String, dynamic>?;

      // Parse each path
      for (final pathEntry in paths.entries) {
        final path = pathEntry.key;
        final pathItemValue = pathEntry.value;
        
        // Handle YAML parsing
        if (pathItemValue is! Map<String, dynamic>) {
          continue;
        }
        final pathItem = pathItemValue;

        // Parse each HTTP method in the path
        for (final methodEntry in pathItem.entries) {
          final method = methodEntry.key.toUpperCase();
          if (!['GET', 'POST', 'PUT', 'PATCH', 'DELETE'].contains(method)) {
            continue;
          }

          try {
            final operation = methodEntry.value as Map<String, dynamic>;
            final api = await _createApiFromOperation(
              operation,
              method,
              serverUrl,
              path,
              securitySchemes,
            );

            if (api != null) {
              await _databaseService.insertApi(api);
              // Map API to domain
              final savedApis = await _databaseService.getAllApis();
              final savedApi = savedApis.lastWhere((a) => a.apiName == api.apiName);
              await _databaseService.insertDomainApiMap(
                DomainApiMap(
                  domainId: domain.id!,
                  apiId: savedApi.id!,
                  createdAt: DateTime.now(),
                ),
              );
              importedApis.add(savedApi);
              apisImported++;
            }
          } catch (e) {
            errors.add('Error importing ${method} $path: ${e.toString()}');
            debugPrint('Error importing API: $e');
          }
        }
      }

      return OpenApiImportResult(
        apisImported: apisImported,
        errors: errors,
        importedApis: importedApis,
      );
    } catch (e) {
      return OpenApiImportResult(
        apisImported: 0,
        errors: ['Error parsing OpenAPI spec: ${e.toString()}'],
      );
    }
  }

  Future<Api?> _createApiFromOperation(
    Map<String, dynamic> operation,
    String method,
    String serverUrl,
    String path,
    Map<String, dynamic>? securitySchemes,
  ) async {
    try {
      // Get operation ID or generate from path and method
      final operationId = operation['operationId'] as String?;
      final summary = operation['summary'] as String?;
      final description = operation['description'] as String?;
      
      String apiName = operationId ?? 
                       summary ?? 
                       '${method} ${path.replaceAll('/', '_').replaceAll('{', '').replaceAll('}', '')}';
      
      // Build full endpoint URL
      String endpoint = '$serverUrl$path';
      
      // Get request body
      String? bodyTemplate;
      final requestBody = operation['requestBody'] as Map<String, dynamic>?;
      if (requestBody != null) {
        final content = requestBody['content'] as Map<String, dynamic>?;
        if (content != null) {
          // Try to get JSON schema
          final jsonContent = content['application/json'] as Map<String, dynamic>?;
          if (jsonContent != null) {
            final schema = jsonContent['schema'] as Map<String, dynamic>?;
            if (schema != null) {
              // Create example JSON from schema
              bodyTemplate = _generateExampleFromSchema(schema);
            } else {
              // Use example if available
              final example = jsonContent['example'];
              if (example != null) {
                bodyTemplate = jsonEncode(example);
              }
            }
          }
        }
      }

      // Get headers from parameters
      final parameters = operation['parameters'] as List<dynamic>?;
      final headers = <String, String>{};
      
      if (parameters != null) {
        for (final param in parameters) {
          final paramMap = param as Map<String, dynamic>;
          final paramIn = paramMap['in'] as String?;
          if (paramIn == 'header') {
            final name = paramMap['name'] as String? ?? '';
            final schema = paramMap['schema'] as Map<String, dynamic>?;
            String? defaultValue;
            if (schema != null) {
              defaultValue = schema['default']?.toString();
            }
            if (defaultValue == null) {
              defaultValue = paramMap['default']?.toString();
            }
            if (name.isNotEmpty) {
              headers[name] = defaultValue ?? '';
            }
          }
        }
      }

      // Get security/authentication
      String? authType;
      String? authKey;
      final security = operation['security'] as List<dynamic>?;
      if (security != null && security.isNotEmpty) {
        final securityItem = security[0] as Map<String, dynamic>;
        for (final secEntry in securityItem.entries) {
          final schemeName = secEntry.key;
          final scheme = securitySchemes?[schemeName] as Map<String, dynamic>?;
          if (scheme != null) {
            final type = scheme['type'] as String? ?? '';
            if (type == 'http') {
              final schemeValue = scheme['scheme'] as String? ?? '';
              if (schemeValue == 'bearer') {
                authType = 'Bearer';
                authKey = ''; // User will need to fill this
              } else if (schemeValue == 'basic') {
                authType = 'Basic';
                authKey = '';
              }
            } else if (type == 'apiKey') {
              authType = 'ApiKey';
              authKey = '';
            }
            break;
          }
        }
      }

      // If no security in operation, check global security
      if (authType == null && securitySchemes != null && securitySchemes.isNotEmpty) {
        final firstScheme = securitySchemes.values.first as Map<String, dynamic>;
        final type = firstScheme['type'] as String? ?? '';
        if (type == 'http') {
          final schemeValue = firstScheme['scheme'] as String? ?? '';
          if (schemeValue == 'bearer') {
            authType = 'Bearer';
            authKey = '';
          }
        } else if (type == 'apiKey') {
          authType = 'ApiKey';
          authKey = '';
        }
      }

      return Api(
        apiName: apiName,
        apiEndpoint: endpoint,
        method: method,
        authType: authType,
        authKey: authKey,
        headers: jsonEncode(headers),
        bodyTemplate: bodyTemplate,
        createdAt: DateTime.now(),
      );
    } catch (e) {
      debugPrint('Error creating API from operation: $e');
      return null;
    }
  }

  String _generateExampleFromSchema(Map<String, dynamic> schema) {
    try {
      final type = schema['type'] as String?;
      final properties = schema['properties'] as Map<String, dynamic>?;
      
      if (type == 'object' && properties != null) {
        final example = <String, dynamic>{};
        for (final propEntry in properties.entries) {
          final propName = propEntry.key;
          final propSchema = propEntry.value as Map<String, dynamic>;
          final propType = propSchema['type'] as String?;
          
          if (propType == 'string') {
            example[propName] = propSchema['example'] ?? '';
          } else if (propType == 'integer' || propType == 'number') {
            example[propName] = propSchema['example'] ?? 0;
          } else if (propType == 'boolean') {
            example[propName] = propSchema['example'] ?? false;
          } else if (propType == 'array') {
            example[propName] = [];
          } else if (propType == 'object') {
            example[propName] = _generateExampleFromSchema(propSchema);
          }
        }
        return jsonEncode(example);
      }
      
      // Fallback to empty object
      return '{}';
    } catch (e) {
      return '{}';
    }
  }
}

class OpenApiImportResult {
  final int apisImported;
  final List<String> errors;
  final List<Api> importedApis;

  OpenApiImportResult({
    required this.apisImported,
    required this.errors,
    this.importedApis = const [],
  });

  bool get hasErrors => errors.isNotEmpty;
  bool get isSuccess => apisImported > 0;
}

