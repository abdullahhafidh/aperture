class ApiCallHistory {
  final int? id;
  final int apiId;
  final String apiName;
  final String endpoint;
  final String method;
  final String requestHeaders; // JSON string
  final String? requestBody;
  final int statusCode;
  final String responseHeaders; // JSON string
  final String responseBody;
  final bool isSuccess;
  final String? errorMessage;
  final DateTime createdAt;
  final int? durationMs; // Request duration in milliseconds

  ApiCallHistory({
    this.id,
    required this.apiId,
    required this.apiName,
    required this.endpoint,
    required this.method,
    required this.requestHeaders,
    this.requestBody,
    required this.statusCode,
    required this.responseHeaders,
    required this.responseBody,
    required this.isSuccess,
    this.errorMessage,
    required this.createdAt,
    this.durationMs,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'api_id': apiId,
      'api_name': apiName,
      'endpoint': endpoint,
      'method': method,
      'request_headers': requestHeaders,
      'request_body': requestBody,
      'status_code': statusCode,
      'response_headers': responseHeaders,
      'response_body': responseBody,
      'is_success': isSuccess ? 1 : 0,
      'error_message': errorMessage,
      'created_at': createdAt.toIso8601String(),
      'duration_ms': durationMs,
    };
  }

  factory ApiCallHistory.fromMap(Map<String, dynamic> map) {
    return ApiCallHistory(
      id: map['id'] as int?,
      apiId: map['api_id'] as int,
      apiName: map['api_name'] as String,
      endpoint: map['endpoint'] as String,
      method: map['method'] as String,
      requestHeaders: map['request_headers'] as String,
      requestBody: map['request_body'] as String?,
      statusCode: map['status_code'] as int,
      responseHeaders: map['response_headers'] as String,
      responseBody: map['response_body'] as String,
      isSuccess: (map['is_success'] as int) == 1,
      errorMessage: map['error_message'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      durationMs: map['duration_ms'] as int?,
    );
  }
}

