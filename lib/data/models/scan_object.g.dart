// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'scan_object.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ScanObject _$ScanObjectFromJson(Map<String, dynamic> json) => ScanObject(
      id: json['id'] as String?,
      scanGuid: json['scanGuid'] as String?,
      startTimestamp: json['startTimestamp'] as String?,
      endTimestamp: json['endTimestamp'] as String?,
      facilityId: json['facilityId'] as String?,
      lotId: json['lotId'] as String?,
      lotName: json['lotName'] as String?,
      scanFinished: json['scanFinished'] as bool?,
      facilityName: json['facilityName'] as String?,
      vehiclesData: (json['vehiclesData'] as List<dynamic>?)
              ?.map((e) => VehicleData.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$ScanObjectToJson(ScanObject instance) =>
    <String, dynamic>{
      'id': instance.id,
      'scanGuid': instance.scanGuid,
      'startTimestamp': instance.startTimestamp,
      'endTimestamp': instance.endTimestamp,
      'facilityId': instance.facilityId,
      'lotId': instance.lotId,
      'lotName': instance.lotName,
      'scanFinished': instance.scanFinished,
      'facilityName': instance.facilityName,
      'vehiclesData': instance.vehiclesData,
    };

VehicleData _$VehicleDataFromJson(Map<String, dynamic> json) => VehicleData(
      id: json['id'] as String?,
      vehicleImage: json['vehicleImage'] as String?,
      croppedImage: json['croppedImage'] as String?,
      plateNumber: json['plateNumber'] as String?,
      licensePlateCoordinates: json['licensePlateCoordinates'] == null
          ? null
          : LicensePlateCoordinates.fromJson(
              json['licensePlateCoordinates'] as Map<String, dynamic>),
      state: json['state'] as String?,
      timeStamp: json['timeStamp'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$VehicleDataToJson(VehicleData instance) =>
    <String, dynamic>{
      'id': instance.id,
      'vehicleImage': instance.vehicleImage,
      'croppedImage': instance.croppedImage,
      'plateNumber': instance.plateNumber,
      'state': instance.state,
      'timeStamp': instance.timeStamp,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'licensePlateCoordinates': instance.licensePlateCoordinates,
    };

LicensePlateCoordinates _$LicensePlateCoordinatesFromJson(
        Map<String, dynamic> json) =>
    LicensePlateCoordinates(
      x: (json['x'] as num?)?.toInt(),
      y: (json['y'] as num?)?.toInt(),
      width: (json['width'] as num?)?.toInt(),
      height: (json['height'] as num?)?.toInt(),
    );

Map<String, dynamic> _$LicensePlateCoordinatesToJson(
        LicensePlateCoordinates instance) =>
    <String, dynamic>{
      'x': instance.x,
      'y': instance.y,
      'width': instance.width,
      'height': instance.height,
    };
