import '../../domain/entities/ration_item.dart';

class RationRepository {
  const RationRepository();

  List<RationItem> get items => const [
        RationItem(name: 'Rice', category: 'Cereals', quantity: 18, unit: 'kg', status: RationStatus.healthy),
        RationItem(name: 'Wheat flour', category: 'Cereals', quantity: 7, unit: 'kg', status: RationStatus.low),
        RationItem(name: 'Toor dal', category: 'Pulses', quantity: 3, unit: 'kg', status: RationStatus.critical),
        RationItem(name: 'Cooking oil', category: 'Essentials', quantity: 5, unit: 'L', status: RationStatus.healthy),
      ];
}
