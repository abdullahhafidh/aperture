class DomainApiMap {
  final int? id;
  final int domainId;
  final int apiId;
  final DateTime createdAt;

  DomainApiMap({
    this.id,
    required this.domainId,
    required this.apiId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'domain_id': domainId,
      'api_id': apiId,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory DomainApiMap.fromMap(Map<String, dynamic> map) {
    return DomainApiMap(
      id: map['id'] as int?,
      domainId: map['domain_id'] as int,
      apiId: map['api_id'] as int,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

