import 'produce_model.dart';

/// A farm as seen by a shop owner.
///
/// The backend has no separate "farm" record yet, so farms are built from
/// the product list: every farmer who has an active listing shows up once.
class FarmModel {
  final String id;
  final String name;
  final String location;
  final int activeListings;
  final String? profilePictureUrl;
  final String? coverImageUrl;

  const FarmModel({
    required this.id,
    required this.name,
    required this.location,
    required this.activeListings,
    this.profilePictureUrl,
    this.coverImageUrl,
  });

  static List<FarmModel> fromProducts(List<ProduceModel> products) {
    final byFarmer = <String, List<ProduceModel>>{};
    for (final p in products) {
      byFarmer.putIfAbsent(p.farmerId, () => []).add(p);
    }
    return byFarmer.entries.map((e) {
      final first = e.value.first;
      return FarmModel(
        id: e.key,
        name: "${first.farmName}'s farm",
        location: first.location,
        activeListings: e.value.length,
      );
    }).toList();
  }
}
