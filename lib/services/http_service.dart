import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/api.dart';
import '../models/api_call_history.dart';
import '../services/database_service.dart';

class HttpService {
  final DatabaseService _databaseService = DatabaseService();

  Future<ApiResponse> executeApi(Api api) async {
    final startTime = DateTime.now();
    Map<String, String> headers = {};
    String? body;
    
    try {
      final uri = Uri.parse(api.apiEndpoint);
      
      // Parse headers from JSON string
      if (api.headers.isNotEmpty) {
        try {
          final headersMap = jsonDecode(api.headers) as Map<String, dynamic>;
          headers = headersMap.map((key, value) => MapEntry(key, value.toString()));
        } catch (e) {
          // If headers is not valid JSON, treat it as empty
        }
      }

      // Add auth header if auth type and key are provided
      if (api.authType != null && api.authKey != null) {
        switch (api.authType?.toLowerCase()) {
          case 'bearer':
            headers['Authorization'] = 'Bearer ${api.authKey}';
            break;
          case 'basic':
            headers['Authorization'] = 'Basic ${api.authKey}';
            break;
          case 'apikey':
            headers['X-API-Key'] = api.authKey!;
            break;
          default:
            headers['Authorization'] = api.authKey!;
        }
      }

      // Set content-type if body is present
      if (api.bodyTemplate != null && api.bodyTemplate!.isNotEmpty) {
        headers['Content-Type'] = 'application/json';
      }

      http.Response response;

      // Parse body template if present
      if (api.bodyTemplate != null && api.bodyTemplate!.isNotEmpty) {
        try {
          // Validate JSON
          jsonDecode(api.bodyTemplate!);
          body = api.bodyTemplate;
        } catch (e) {
          // If not valid JSON, use as-is
          body = api.bodyTemplate;
        }
      }

      // Execute request based on method
      switch (api.method.toUpperCase()) {
        case 'GET':
          response = await http.get(uri, headers: headers);
          break;
        case 'POST':
          response = await http.post(uri, headers: headers, body: body);
          break;
        case 'PUT':
          response = await http.put(uri, headers: headers, body: body);
          break;
        case 'PATCH':
          response = await http.patch(uri, headers: headers, body: body);
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers, body: body);
          break;
        default:
          throw Exception('Unsupported HTTP method: ${api.method}');
      }

      final endTime = DateTime.now();
      final duration = endTime.difference(startTime).inMilliseconds;

      final apiResponse = ApiResponse(
        statusCode: response.statusCode,
        headers: response.headers,
        body: response.body,
        isSuccess: response.statusCode >= 200 && response.statusCode < 300,
        durationMs: duration,
        contentSize: response.bodyBytes.length,
      );

      // Save to history
      await _saveToHistory(
        api: api,
        requestHeaders: headers,
        requestBody: body,
        response: apiResponse,
        duration: duration,
      );

      return apiResponse;
    } catch (e) {
      final endTime = DateTime.now();
      final duration = endTime.difference(startTime).inMilliseconds;

      final errorResponse = ApiResponse(
        statusCode: 0,
        headers: {},
        body: 'Error: ${e.toString()}',
        isSuccess: false,
        durationMs: duration,
        contentSize: 0,
      );

      // Save error to history
      if (api.id != null) {
        await _saveToHistory(
          api: api,
          requestHeaders: headers,
          requestBody: body,
          response: errorResponse,
          duration: duration,
          errorMessage: e.toString(),
        );
      }

      return errorResponse;
    }
  }

  Future<void> _saveToHistory({
    required Api api,
    required Map<String, String> requestHeaders,
    String? requestBody,
    required ApiResponse response,
    required int duration,
    String? errorMessage,
  }) async {
    try {
      if (api.id == null) return;

      final history = ApiCallHistory(
        apiId: api.id!,
        apiName: api.apiName,
        endpoint: api.apiEndpoint,
        method: api.method,
        requestHeaders: jsonEncode(requestHeaders),
        requestBody: requestBody,
        statusCode: response.statusCode,
        responseHeaders: jsonEncode(response.headers),
        responseBody: response.body,
        isSuccess: response.isSuccess,
        errorMessage: errorMessage,
        createdAt: DateTime.now(),
        durationMs: duration,
      );

      await _databaseService.insertApiCallHistory(history);
    } catch (e) {
      // Silently fail - don't break API execution if history save fails
      print('Error saving API call history: $e');
    }
  }
}

class ApiResponse {
  final int statusCode;
  final Map<String, String> headers;
  final String body;
  final bool isSuccess;
  final int durationMs;
  final int contentSize;

  ApiResponse({
    required this.statusCode,
    required this.headers,
    required this.body,
    required this.isSuccess,
    this.durationMs = 0,
    this.contentSize = 0,
  });
}

