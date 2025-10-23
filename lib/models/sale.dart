class Sale {
  final int? id;
  final String? createdAt;

  Sale({
    this.id,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'id': id,
    };
    if (createdAt != null) {
      map['created_at'] = createdAt;
    }
    return map;
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as int?,
      createdAt: map['created_at'] as String?,
    );
  }
}
