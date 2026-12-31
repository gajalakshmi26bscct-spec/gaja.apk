import '../../domain/entities/ration_item.dart';

class RationRepository {
  const RationRepository();

  List<RationItem> get items => const [
        RationItem(name: 'Rice', category: 'Cereals', quantity: 18, unit: 'kg', status: RationStatus.inStock),
        RationItem(name: 'Wheat', category: 'Cereals', quantity: 7, unit: 'kg', status: RationStatus.inStock),
        RationItem(name: 'Sugar', category: 'Essentials', quantity: 2, unit: 'kg', status: RationStatus.lowStock),
        RationItem(name: 'Toor Dal', category: 'Pulses', quantity: 3, unit: 'kg', status: RationStatus.inStock),
        RationItem(name: 'Moong Dal', category: 'Pulses', quantity: 0, unit: 'kg', status: RationStatus.outOfStock),
        RationItem(name: 'Cooking Oil', category: 'Essentials', quantity: 5, unit: 'L', status: RationStatus.inStock),
        RationItem(name: 'Salt', category: 'Essentials', quantity: 0, unit: 'kg', status: RationStatus.outOfStock),
      ];
}
