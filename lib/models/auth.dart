class Auth {
  final int? id;
  final String passwordHash;
  final String? createdAt;
  final String? updatedAt;

  Auth({
    this.id,
    required this.passwordHash,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'password_hash': passwordHash,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory Auth.fromMap(Map<String, dynamic> map) {
    return Auth(
      id: map['id'] as int?,
      passwordHash: map['password_hash'] as String,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }
}
