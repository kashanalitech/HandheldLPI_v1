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
      levelId: json['levelId'] as String?,
      areaId: json['areaId'] as String?,
      rowId: json['rowId'] as String?,
      scanFinished: json['scanFinished'] as bool?,
      facilityName: json['facilityName'] as String?,
      rowName: json['rowName'] as String?,
      levelName: json['levelName'] as String?,
      areaName: json['areaName'] as String?,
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
      'levelId': instance.levelId,
      'areaId': instance.areaId,
      'rowId': instance.rowId,
      'scanFinished': instance.scanFinished,
      'facilityName': instance.facilityName,
      'rowName': instance.rowName,
      'levelName': instance.levelName,
      'areaName': instance.areaName,
      'vehiclesData': instance.vehiclesData,
    };

VehicleData _$VehicleDataFromJson(Map<String, dynamic> json) => VehicleData(
      sideId: json['sideId'] as String?,
      id: json['id'] as String?,
      vehicleImage: json['vehicleImage'] as String?,
      croppedImage: json['croppedImage'] as String?,
      plateNumber: json['plateNumber'] as String?,
      licensePlateCoordinates: json['licensePlateCoordinates'] == null
          ? null
          : LicensePlateCoordinates.fromJson(
              json['licensePlateCoordinates'] as Map<String, dynamic>),
      state: json['state'] as String?,
      sideName: json['sideName'] as String?,
      timeStamp: json['timeStamp'] as String?,
    );

Map<String, dynamic> _$VehicleDataToJson(VehicleData instance) =>
    <String, dynamic>{
      'sideId': instance.sideId,
      'id': instance.id,
      'vehicleImage': instance.vehicleImage,
      'croppedImage': instance.croppedImage,
      'plateNumber': instance.plateNumber,
      'state': instance.state,
      'sideName': instance.sideName,
      'timeStamp': instance.timeStamp,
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
