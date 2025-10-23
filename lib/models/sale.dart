class Sale {
  final int? id;
  final String? createdAt;

  Sale({
    this.id,
    this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'created_at': createdAt,
    };
  }

  factory Sale.fromMap(Map<String, dynamic> map) {
    return Sale(
      id: map['id'] as int?,
      createdAt: map['created_at'] as String?,
    );
  }
}
