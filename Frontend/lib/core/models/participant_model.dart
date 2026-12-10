import '../services/api_service.dart';

/// Public identity of the other side of a chat or an order.
///
/// Mirrors `users.public.public_profile_data` on the backend. It never carries
/// private data such as email or phone numbers.
class ParticipantModel {
  final int? id;
  final String username;
  final String role;
  final String displayName;
  final String fullName;
  final String? profilePictureUrl;
  final String? coverImageUrl;
  final String district;
  final String address;
  final String companyName;
  final String businessType;
  final String companyAddress;

  const ParticipantModel({
    required this.id,
    required this.username,
    required this.role,
    required this.displayName,
    this.fullName = '',
    this.profilePictureUrl,
    this.coverImageUrl,
    this.district = '',
    this.address = '',
    this.companyName = '',
    this.businessType = '',
    this.companyAddress = '',
  });

  factory ParticipantModel.fromJson(Map<String, dynamic> json) {
    final username = (json['username'] as String?) ?? '';
    final displayName = (json['display_name'] as String?) ?? '';
    final fallbackName = username.contains('@')
        ? username.split('@').first
        : username;

    return ParticipantModel(
      id: _asInt(json['id']),
      username: username,
      role: (json['role'] as String?) ?? '',
      displayName: displayName.trim().isNotEmpty
          ? displayName
          : (fallbackName.isNotEmpty ? fallbackName : 'Doko user'),
      fullName: (json['full_name'] as String?) ?? '',
      profilePictureUrl: resolveApiUrl(json['profile_picture'] as String?),
      coverImageUrl: resolveApiUrl(json['cover_image'] as String?),
      district: (json['district'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      companyName: (json['company_name'] as String?) ?? '',
      businessType: (json['business_type'] as String?) ?? '',
      companyAddress: (json['company_address'] as String?) ?? '',
    );
  }

  bool get isBusiness => role == 'business';

  /// Best available place label for cards and headers.
  String get place {
    final parts = [
      companyAddress,
      address,
      district,
    ].map((part) => part.trim()).where((part) => part.isNotEmpty);
    return parts.join(', ');
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse('$value');
  }
}
