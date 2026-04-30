class OfficeModel {
  final int id;
  final String name;
  final int? floor;

  OfficeModel({
    required this.id,
    required this.name,
    this.floor,
  });

  factory OfficeModel.fromJson(Map<String, dynamic> json) {
    return OfficeModel(
      id:    json['id'],
      name:  json['name'],
      floor: json['floor'],
    );
  }
}