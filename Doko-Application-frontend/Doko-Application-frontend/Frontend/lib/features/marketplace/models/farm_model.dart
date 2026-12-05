/// Represents a farm profile shown in the "Farms near you" row and the
/// Browse screen's Farms tab.
class FarmModel {
  final String id;
  final String name;
  final String location;
  final String imageAsset;
  final double rating;
  final int followers;
  final String phoneNumber;
  final int activeListings;

  const FarmModel({
    required this.id,
    required this.name,
    required this.location,
    required this.imageAsset,
    required this.rating,
    required this.followers,
    required this.phoneNumber,
    required this.activeListings,
  });
}

/// Placeholder demo data — replace with a real API/Firestore call once
/// the backend (Section 2.3, System Architecture) is connected.
const List<FarmModel> demoFarms = [
  FarmModel(id: 'f1', name: 'Sunrise Farm', location: 'Lalitpur, Khokana', imageAsset: 'assets/images/farm_sunrise.jpg', rating: 4.9, followers: 126, phoneNumber: '+977 9841234567', activeListings: 4),
  FarmModel(id: 'f2', name: 'Hillside Growers', location: 'Bhaktapur, Nagarkot', imageAsset: 'assets/images/farm_hillside.jpg', rating: 4.7, followers: 84, phoneNumber: '+977 9812345678', activeListings: 3),
  FarmModel(id: 'f3', name: 'Green Valley', location: 'Kathmandu, Tokha', imageAsset: 'assets/images/farm_greenvalley.jpg', rating: 4.6, followers: 61, phoneNumber: '+977 9823456789', activeListings: 5),
  FarmModel(id: 'f4', name: "Sita's Organic Patch", location: 'Bhaktapur, Nagarkot', imageAsset: 'assets/images/farm_sita.jpg', rating: 4.8, followers: 102, phoneNumber: '+977 9834567890', activeListings: 2),
];