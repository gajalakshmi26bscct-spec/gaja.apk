enum RationStatus { inStock, lowStock, outOfStock }

class RationItem {
  const RationItem({
    required this.name,
    required this.category,
    required this.quantity,
    required this.unit,
    required this.status,
  });

  final String name;
  final String category;
  final int quantity;
  final String unit;
  final RationStatus status;
}
