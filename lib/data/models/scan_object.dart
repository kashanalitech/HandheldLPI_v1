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
  final String? lotId;
  final String? lotName;
  final bool? scanFinished;
  final String? facilityName;

  @TypeConverters([VehiclesDataConverter])
  final List<VehicleData> vehiclesData;

  ScanObject({
    required this.id,
    required this.scanGuid,
    required this.startTimestamp,
    required this.endTimestamp,
    required this.facilityId,
    required this.lotId,
    required this.lotName,
    required this.scanFinished,
    required this.facilityName,
    this.vehiclesData = const [],
  });

  factory ScanObject.fromJson(Map<String, dynamic> json) =>
      _$ScanObjectFromJson(json);

  Map<String, dynamic> toJson() => _$ScanObjectToJson(this);
}

@JsonSerializable()
class VehicleData {
  String? id;
  String? vehicleImage;
  String? croppedImage;
  String? plateNumber;
  String? state;
  final String? timeStamp;
  final double? latitude;
  final double? longitude;

  @TypeConverters([LicensePlateCoordinatesConverter])
  final LicensePlateCoordinates? licensePlateCoordinates;

  VehicleData({
    this.id,
    this.vehicleImage,
    this.croppedImage,
    this.plateNumber,
    this.licensePlateCoordinates,
    this.state,
    required this.timeStamp,
    this.latitude,
    this.longitude,
  });

  String? get imagePath => (croppedImage != null && croppedImage!.trim().isNotEmpty)
      ? croppedImage
      : (vehicleImage != null && vehicleImage!.trim().isNotEmpty ? vehicleImage : null);

  bool get isManualEntry => imagePath == null || imagePath!.isEmpty;

  bool get isManual => isManualEntry;

  factory VehicleData.fromJson(Map<String, dynamic> json) =>
      _$VehicleDataFromJson(json);

  factory VehicleData.fromApiJson(Map<String, dynamic> json) {
    final plate = json['plateNumber']?.toString() ??
        json['plate_number']?.toString() ??
        json['plate']?.toString() ??
        json['licensePlate']?.toString() ??
        '';

    final state = json['state']?.toString() ??
        json['plate_state']?.toString() ??
        json['region']?.toString() ??
        '';

    final timeStamp = json['timeStamp']?.toString() ??
        json['timestamp']?.toString() ??
        json['time_stamp']?.toString() ??
        json['created_at']?.toString() ??
        json['createdAt']?.toString() ??
        DateTime.now().toUtc().toIso8601String();

    final lat = (json['latitude'] as num?)?.toDouble() ??
        (json['lat'] as num?)?.toDouble() ??
        double.tryParse(
            json['latitude']?.toString() ?? json['lat']?.toString() ?? '');
    final lng = (json['longitude'] as num?)?.toDouble() ??
        (json['lng'] as num?)?.toDouble() ??
        (json['long'] as num?)?.toDouble() ??
        (json['lon'] as num?)?.toDouble() ??
        double.tryParse(json['longitude']?.toString() ??
            json['lng']?.toString() ??
            json['long']?.toString() ??
            '');

    final cropped = json['croppedImage']?.toString() ??
        json['cropped_image']?.toString() ??
        json['crop_image']?.toString() ??
        json['croppedImageUrl']?.toString() ??
        json['cropped_image_url']?.toString() ??
        json['imagePath']?.toString() ??
        json['image_path']?.toString();

    final vehicleImg = json['vehicleImage']?.toString() ??
        json['vehicle_image']?.toString() ??
        json['vehicleImageUrl']?.toString() ??
        json['vehicle_image_url']?.toString() ??
        json['image']?.toString();

    final id = json['id']?.toString() ??
        json['guid']?.toString() ??
        json['scan_id']?.toString() ??
        json['scanGuid']?.toString() ??
        '';

    return VehicleData(
      id: id.isNotEmpty ? id : null,
      plateNumber: plate,
      state: state,
      timeStamp: timeStamp,
      latitude: lat,
      longitude: lng,
      croppedImage: cropped,
      vehicleImage: vehicleImg,
    );
  }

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
