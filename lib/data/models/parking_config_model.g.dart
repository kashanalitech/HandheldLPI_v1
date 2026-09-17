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
      levels: (json['levels'] as List<dynamic>?)
              ?.map((e) => Level.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      areas: (json['areas'] as List<dynamic>?)
              ?.map((e) => Area.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      rows: (json['rows'] as List<dynamic>?)
              ?.map((e) => RowData.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$ParkingConfigModelToJson(ParkingConfigModel instance) =>
    <String, dynamic>{
      'facility_id': instance.facility_id,
      'facility_name': instance.facility_name,
      'facility_desc': instance.facility_desc,
      'levels': instance.levels,
      'areas': instance.areas,
      'rows': instance.rows,
    };

Level _$LevelFromJson(Map<String, dynamic> json) => Level(
      level_id: json['level_id'] as String?,
      level_name: json['level_name'] as String?,
    );

Map<String, dynamic> _$LevelToJson(Level instance) => <String, dynamic>{
      'level_id': instance.level_id,
      'level_name': instance.level_name,
    };

Area _$AreaFromJson(Map<String, dynamic> json) => Area(
      area_id: json['area_id'] as String?,
      area_name: json['area_name'] as String?,
      level_id: json['level_id'] as String?,
    );

Map<String, dynamic> _$AreaToJson(Area instance) => <String, dynamic>{
      'area_id': instance.area_id,
      'area_name': instance.area_name,
      'level_id': instance.level_id,
    };

RowData _$RowDataFromJson(Map<String, dynamic> json) => RowData(
      row_id: json['row_id'] as String?,
      row_name: json['row_name'] as String?,
      level_id: json['level_id'] as String?,
      area_id: json['area_id'] as String?,
      next_row_direction: json['next_row_direction'] as String?,
      next_row_id: json['next_row_id'] as String?,
      start: json['start'] as bool?,
      finish: json['finish'] as bool?,
      left_side: json['left_side'] == null
          ? null
          : Side.fromJson(json['left_side'] as Map<String, dynamic>),
      right_side: json['right_side'] == null
          ? null
          : Side.fromJson(json['right_side'] as Map<String, dynamic>),
    );

Map<String, dynamic> _$RowDataToJson(RowData instance) => <String, dynamic>{
      'row_id': instance.row_id,
      'row_name': instance.row_name,
      'level_id': instance.level_id,
      'area_id': instance.area_id,
      'next_row_direction': instance.next_row_direction,
      'next_row_id': instance.next_row_id,
      'start': instance.start,
      'finish': instance.finish,
      'left_side': instance.left_side,
      'right_side': instance.right_side,
    };

Side _$SideFromJson(Map<String, dynamic> json) => Side(
      side_name: json['side_name'] as String?,
      side_id: json['side_id'] as String?,
    );

Map<String, dynamic> _$SideToJson(Side instance) => <String, dynamic>{
      'side_name': instance.side_name,
      'side_id': instance.side_id,
    };
