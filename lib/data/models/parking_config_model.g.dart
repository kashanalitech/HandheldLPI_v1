// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'parking_config_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ParkingConfigModel _$ParkingConfigModelFromJson(Map<String, dynamic> json) =>
    ParkingConfigModel(
      facility_id: json['facility_id'] as String?,
      facility_name: json['facility_name'] as String?,
      facility_desc: json['facility_desc'] as String?,
      lots: (json['lots'] as List<dynamic>?)
              ?.map((e) => ParkingLot.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$ParkingConfigModelToJson(ParkingConfigModel instance) =>
    <String, dynamic>{
      'facility_id': instance.facility_id,
      'facility_name': instance.facility_name,
      'facility_desc': instance.facility_desc,
      'lots': instance.lots,
    };

ParkingLot _$ParkingLotFromJson(Map<String, dynamic> json) => ParkingLot(
      lot_id: json['lot_id'] as String?,
      lot_name: json['lot_name'] as String?,
    );

Map<String, dynamic> _$ParkingLotToJson(ParkingLot instance) =>
    <String, dynamic>{
      'lot_id': instance.lot_id,
      'lot_name': instance.lot_name,
    };
