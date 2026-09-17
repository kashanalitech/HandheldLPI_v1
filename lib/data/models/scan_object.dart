import 'package:floor/floor.dart';
import 'package:json_annotation/json_annotation.dart';

import 'converter.dart';

part 'scan_object.g.dart';

@JsonSerializable()
@Entity(tableName: 'scan_object')
class ScanObject {
  @PrimaryKey()
  final String? id;
  final String? scanGuid;
  final String? startTimestamp;
  final String? endTimestamp;
  final String? facilityId;
  final String? levelId;
  final String? areaId;
  final String? rowId;
  final bool? scanFinished;
  final String? facilityName;
  final String? rowName;
  final String? levelName;
  final String? areaName;

  @TypeConverters([VehiclesDataConverter])
  final List<VehicleData> vehiclesData;

  ScanObject({
    required this.id,
    required this.scanGuid,
    required this.startTimestamp,
    required this.endTimestamp,
    required this.facilityId,
    required this.levelId,
    required this.areaId,
    required this.rowId,
    required this.scanFinished,
    required this.facilityName,
    required this.rowName,
    required  this.levelName,
    required  this.areaName,
    this.vehiclesData = const [],
  });

  factory ScanObject.fromJson(Map<String, dynamic> json) =>
      _$ScanObjectFromJson(json);

  Map<String, dynamic> toJson() => _$ScanObjectToJson(this);
}

@JsonSerializable()
class VehicleData {
  final String? sideId;
  String? id;
  String? vehicleImage;
  String? croppedImage;
  String? plateNumber;
  String? state;
  final String? sideName;
  final String? timeStamp;

  @TypeConverters([LicensePlateCoordinatesConverter])
  final LicensePlateCoordinates? licensePlateCoordinates;

  VehicleData({
    required this.sideId,
    this.id,
    this.vehicleImage,
    this.croppedImage,
    this.plateNumber,
    this.licensePlateCoordinates,
    this.state,
    required this.sideName,
    required this.timeStamp,
  });

  factory VehicleData.fromJson(Map<String, dynamic> json) =>
      _$VehicleDataFromJson(json);

  Map<String, dynamic> toJson() => _$VehicleDataToJson(this);
}

@JsonSerializable()
class LicensePlateCoordinates {
  final int? x;
  final int? y;
  final int? width;
  final int? height;

  LicensePlateCoordinates({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  factory LicensePlateCoordinates.fromJson(Map<String, dynamic> json) =>
      _$LicensePlateCoordinatesFromJson(json);

  Map<String, dynamic> toJson() => _$LicensePlateCoordinatesToJson(this);
}
