import 'office_model.dart';

class FloorModel {
  final int floorId;
  final int floorNumber;
  final List<OfficeModel> offices;

  FloorModel({
    required this.floorId,
    required this.floorNumber,
    required this.offices,
  });

  factory FloorModel.fromJson(Map<String, dynamic> json) {
    return FloorModel(
      floorId:      json['floorId'],
      floorNumber:  json['floorNumber'],
      offices: (json['offices'] as List)
          .map((o) => OfficeModel.fromJson(o))
          .toList(),
    );
  }
}