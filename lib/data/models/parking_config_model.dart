import 'package:floor/floor.dart';
import 'package:json_annotation/json_annotation.dart';

import 'converter.dart';

part 'parking_config_model.g.dart';

@JsonSerializable()
@Entity(tableName: 'parking_config')
class ParkingConfigModel {
  @PrimaryKey()
  final String? facility_id;
  final String? facility_name;
  final String? facility_desc;

  // Use empty lists if the data is missing for levels, areas, or rows.
  @TypeConverters([LevelListConverter])
  final List<Level> levels;

  @TypeConverters([AreaListConverter])
  final List<Area> areas;

  @TypeConverters([RowListConverter])
  final List<RowData> rows;

  ParkingConfigModel({
    required this.facility_id,
    required this.facility_name,
    required this.facility_desc,
    this.levels = const [],
    this.areas = const [],
    this.rows = const [],
  });

  factory ParkingConfigModel.fromJson(Map<String, dynamic> json) =>
      _$ParkingConfigModelFromJson(json);

  Map<String, dynamic> toJson() => _$ParkingConfigModelToJson(this);
}

@JsonSerializable()
class Level {
  final String? level_id;
  final String? level_name;

  Level({
    required this.level_id,
    required this.level_name,
  });

  factory Level.fromJson(Map<String, dynamic> json) => _$LevelFromJson(json);

  Map<String, dynamic> toJson() => _$LevelToJson(this);
}

@JsonSerializable()
class Area {
  final String? area_id;
  final String? area_name;
  final String? level_id;

  Area({
    required this.area_id,
    required this.area_name,
    required this.level_id,
  });

  factory Area.fromJson(Map<String, dynamic> json) => _$AreaFromJson(json);

  Map<String, dynamic> toJson() => _$AreaToJson(this);
}

@JsonSerializable()
class RowData {
  final String? row_id;
  final String? row_name;
  final String? level_id;
  final String? area_id;
  final String? next_row_direction;
  final String? next_row_id;
  final bool? start;
  final bool? finish;

  @TypeConverters([SideConverter])
  final Side? left_side;
  @TypeConverters([SideConverter])
  final Side? right_side;

  RowData({
    this.row_id,
    this.row_name,
    this.level_id,
    this.area_id,
    this.next_row_direction,
    this.next_row_id,
    this.start,
    this.finish,
    this.left_side,
    this.right_side,
  });

  factory RowData.fromJson(Map<String, dynamic> json) =>
      _$RowDataFromJson(json);

  Map<String, dynamic> toJson() => _$RowDataToJson(this);
}

@JsonSerializable()
class Side {
  final String? side_name;
  final String? side_id;

  Side({
    required this.side_name,
    required this.side_id,
  });

  factory Side.fromJson(Map<String, dynamic> json) => _$SideFromJson(json);

  Map<String, dynamic> toJson() => _$SideToJson(this);
}
