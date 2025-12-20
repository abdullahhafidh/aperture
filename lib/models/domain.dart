class Domain {
  final int? id;
  final String domain;
  final DateTime createdAt;

  Domain({
    this.id,
    required this.domain,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'domain': domain,
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Domain.fromMap(Map<String, dynamic> map) {
    return Domain(
      id: map['id'] as int?,
      domain: map['domain'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Domain copyWith({
    int? id,
    String? domain,
    DateTime? createdAt,
  }) {
    return Domain(
      id: id ?? this.id,
      domain: domain ?? this.domain,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

