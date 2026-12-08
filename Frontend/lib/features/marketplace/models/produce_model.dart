import '../../../core/services/api_service.dart';

/// A product listing from the backend (marketplace.Product).
class ProduceModel {
  final String id;
  final String farmerId;
  final String farmerUsername;
  final String name;
  final String category;
  final String otherCategory;
  final double availableQuantity;
  final String unit;
  final double pricePerUnit;
  final String location;
  final String description;
  final String? imageUrl;
  final bool isActive;

  const ProduceModel({
    required this.id,
    required this.farmerId,
    required this.farmerUsername,
    required this.name,
    required this.category,
    this.otherCategory = '',
    required this.availableQuantity,
    required this.unit,
    required this.pricePerUnit,
    required this.location,
    this.description = '',
    this.imageUrl,
    this.isActive = true,
  });

  factory ProduceModel.fromJson(Map<String, dynamic> json) {
    return ProduceModel(
      id: '${json['id']}',
      farmerId: '${json['farmer']}',
      farmerUsername: (json['farmer_username'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'other',
      otherCategory: (json['other_category'] as String?) ?? '',
      availableQuantity: double.tryParse('${json['available_quantity']}') ?? 0,
      unit: ((json['unit'] as String?) ?? '').trim(),
      pricePerUnit: double.tryParse('${json['price_per_unit']}') ?? 0,
      location: (json['location'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      imageUrl: _resolveImageUrl(json['image'] as String?),
      isActive: (json['is_active'] as bool?) ?? true,
    );
  }

  /// Name of the farm/farmer shown on cards. The list endpoint only sends
  /// the username (an email), so show the part before the "@".
  String get farmName => farmerUsername.contains('@')
      ? farmerUsername.split('@').first
      : farmerUsername;

  /// e.g. "Rs 60/kg"
  String get priceLabel => 'Rs ${_trim(pricePerUnit)}/$unit';

  /// e.g. "50 crates"
  String get quantityLabel => '${_trim(availableQuantity)} $unit';

  /// e.g. "120 kg left"
  String get stockLabel => '$quantityLabel left';

  /// Human-readable category ("Wheat", or the custom name for "other").
  String get categoryLabel {
    if (category == 'other' && otherCategory.isNotEmpty) return otherCategory;
    return category.isEmpty
        ? ''
        : '${category[0].toUpperCase()}${category.substring(1)}';
  }

  /// Legacy bundled fallback used only when a product has no uploaded image.
  String get imageAsset {
    final n = name.toLowerCase();
    const map = {
      'tomato': 'assets/images/produce_tomato.jpg',
      'spinach': 'assets/images/produce_spinach.jpg',
      'potato': 'assets/images/produce_potato.jpg',
      'radish': 'assets/images/produce_radish.jpg',
      'cauliflower': 'assets/images/produce_cauliflower.jpg',
      'onion': 'assets/images/produce_onion.jpg',
    };
    for (final entry in map.entries) {
      if (n.contains(entry.key)) return entry.value;
    }
    return '';
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  static String? _resolveImageUrl(String? raw) {
    final value = (raw ?? '').trim();
    if (value.isEmpty) return null;
    final parsed = Uri.tryParse(value);
    if (parsed != null && parsed.hasScheme) return value;
    return Uri.parse(ApiConfig.baseUrl).resolve(value).toString();
  }
}
