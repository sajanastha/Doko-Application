import '../../../core/widgets/status_badge.dart';

/// An order from the backend (orders.Order).
class OrderModel {
  final String id;
  final String productId;
  final String productName;
  final String buyerUsername;
  final int? buyerProfileId;
  final String farmerUsername;
  final int? farmerProfileId;
  final double quantity;
  final String unit;
  final double unitPrice;
  final double totalPrice;
  final String status; // pending | accepted | rejected | cancelled | completed
  final String note;
  final DateTime? createdAt;

  const OrderModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.buyerUsername,
    this.buyerProfileId,
    required this.farmerUsername,
    this.farmerProfileId,
    required this.quantity,
    required this.unit,
    required this.unitPrice,
    required this.totalPrice,
    required this.status,
    this.note = '',
    this.createdAt,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: '${json['id']}',
      productId: '${json['product']}',
      productName: (json['product_name'] as String?) ?? '',
      buyerUsername: (json['buyer_username'] as String?) ?? '',
      buyerProfileId: _asInt(json['buyer']),
      farmerUsername: (json['farmer_username'] as String?) ?? '',
      farmerProfileId: _asInt(json['farmer']),
      quantity: double.tryParse('${json['quantity']}') ?? 0,
      unit: (json['unit'] as String?) ?? '',
      unitPrice: double.tryParse('${json['unit_price']}') ?? 0,
      totalPrice: double.tryParse('${json['total_price']}') ?? 0,
      status: (json['status'] as String?) ?? 'pending',
      note: (json['note'] as String?) ?? '',
      createdAt: DateTime.tryParse('${json['created_at']}')?.toLocal(),
    );
  }

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';

  /// Orders that are finished one way or another (history).
  bool get isClosed =>
      status == 'rejected' || status == 'cancelled' || status == 'completed';

  /// Sales that count as money coming in.
  bool get countsAsSale => status == 'accepted' || status == 'completed';

  String get quantityLabel => '${_trim(quantity)} $unit';
  String get priceLabel => 'Rs ${_trim(totalPrice)}';
  String get unitPriceLabel => 'Rs ${_trim(unitPrice)}/$unit';

  /// Shop-owner-friendly name for the status.
  String get statusLabel {
    switch (status) {
      case 'accepted':
        return 'Confirmed';
      case 'rejected':
        return 'Declined';
      case 'cancelled':
        return 'Cancelled';
      case 'completed':
        return 'Completed';
      default:
        return 'Pending';
    }
  }

  BadgeType get badgeType {
    switch (status) {
      case 'accepted':
      case 'completed':
        return BadgeType.success;
      case 'rejected':
      case 'cancelled':
        return BadgeType.error;
      default:
        return BadgeType.warning;
    }
  }

  String get timeAgo {
    final created = createdAt;
    if (created == null) return '';
    final diff = DateTime.now().difference(created);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays < 7) return '${diff.inDays} d ago';
    return '${created.day}/${created.month}/${created.year}';
  }

  static String _trim(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse('$value');
  }
}
