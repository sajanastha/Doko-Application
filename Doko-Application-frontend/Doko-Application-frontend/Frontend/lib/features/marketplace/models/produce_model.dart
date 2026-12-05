/// Represents a single produce listing shown on the marketplace,
/// in a horizontal preview row, or in the full Browse grid.
class ProduceModel {
  final String id;
  final String name;
  final String farmName;
  final double pricePerKg;
  final String imageAsset;
  final double rating;
  final bool isSurplus;
  final bool isPreOrder;

  const ProduceModel({
    required this.id,
    required this.name,
    required this.farmName,
    required this.pricePerKg,
    required this.imageAsset,
    this.rating = 0,
    this.isSurplus = false,
    this.isPreOrder = false,
  });
}

/// Placeholder demo data — replace with a real API/Firestore call once
/// the backend (Section 2.3, System Architecture) is connected.
const List<ProduceModel> demoProduce = [
  ProduceModel(id: 'p1', name: 'Fresh tomatoes', farmName: 'Sunrise Farm', pricePerKg: 60, imageAsset: 'assets/images/produce_tomato.jpg', rating: 4.8),
  ProduceModel(id: 'p2', name: 'Local spinach', farmName: 'Sunrise Farm', pricePerKg: 40, imageAsset: 'assets/images/produce_spinach.jpg', rating: 4.6),
  ProduceModel(id: 'p3', name: 'New potatoes', farmName: 'Hillside Growers', pricePerKg: 45, imageAsset: 'assets/images/produce_potato.jpg', rating: 4.7, isSurplus: true),
  ProduceModel(id: 'p4', name: 'White radish', farmName: 'Green Valley', pricePerKg: 25, imageAsset: 'assets/images/produce_radish.jpg', rating: 4.5),
  ProduceModel(id: 'p5', name: 'Cauliflower', farmName: 'Sunrise Farm', pricePerKg: 70, imageAsset: 'assets/images/produce_cauliflower.jpg', rating: 4.9, isPreOrder: true),
  ProduceModel(id: 'p6', name: 'Green onion', farmName: 'Green Valley', pricePerKg: 30, imageAsset: 'assets/images/produce_onion.jpg', rating: 4.4),
];