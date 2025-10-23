class AppSettings {
  final int? id;
  final String storeName;
  final bool isInitialized;
  final String? createdAt;
  final String? updatedAt;

  AppSettings({
    this.id,
    required this.storeName,
    this.isInitialized = false,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'store_name': storeName,
      'is_initialized': isInitialized ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  factory AppSettings.fromMap(Map<String, dynamic> map) {
    return AppSettings(
      id: map['id'] as int?,
      storeName: map['store_name'] as String,
      isInitialized: map['is_initialized'] == 1,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }
}
