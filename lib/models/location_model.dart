class LocationModel {
  final int id;
  final String name;
  final double? latitude;
  final double? longitude;

  LocationModel({
    required this.id,
    required this.name,
    this.latitude,
    this.longitude,
  });

  factory LocationModel.fromJson(Map<String, dynamic> json) {
    return LocationModel(
      id:        json['id'],
      name:      json['name'],
      latitude:  json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
    );
  }
}