class Api {
  final int? id;
  final String apiName;
  final String apiEndpoint;
  final String method;
  final String? authType;
  final String? authKey;
  final String headers; // JSON string
  final String? bodyTemplate; // JSON string
  final DateTime createdAt;

  Api({
    this.id,
    required this.apiName,
    required this.apiEndpoint,
    required this.method,
    this.authType,
    this.authKey,
    required this.headers,
    this.bodyTemplate,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'api_name': apiName,
      'api_endpoint': apiEndpoint,
      'method': method,
      'auth_type': authType,
      'auth_key': authKey,
      'headers': headers,
      'body_template': bodyTemplate,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Api.fromMap(Map<String, dynamic> map) {
    return Api(
      id: map['id'] as int?,
      apiName: map['api_name'] as String,
      apiEndpoint: map['api_endpoint'] as String,
      method: map['method'] as String,
      authType: map['auth_type'] as String?,
      authKey: map['auth_key'] as String?,
      headers: map['headers'] as String,
      bodyTemplate: map['body_template'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Api copyWith({
    int? id,
    String? apiName,
    String? apiEndpoint,
    String? method,
    String? authType,
    String? authKey,
    String? headers,
    String? bodyTemplate,
    DateTime? createdAt,
  }) {
    return Api(
      id: id ?? this.id,
      apiName: apiName ?? this.apiName,
      apiEndpoint: apiEndpoint ?? this.apiEndpoint,
      method: method ?? this.method,
      authType: authType ?? this.authType,
      authKey: authKey ?? this.authKey,
      headers: headers ?? this.headers,
      bodyTemplate: bodyTemplate ?? this.bodyTemplate,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

