enum RationStatus { inStock, lowStock, outOfStock }

class RationItem {
  const RationItem({
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.status,
    this.updatedAt,
  });

  final String name;
  final String category;
  final int quantity;
  final String unit;
  final RationStatus status;
  final DateTime? updatedAt;
}
