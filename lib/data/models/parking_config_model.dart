import 'dart:convert';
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

  @TypeConverters([LotListConverter])
  final List<ParkingLot> lots;

  ParkingConfigModel({
    required this.facility_id,
    required this.facility_name,
    required this.facility_desc,
    this.lots = const [],
  });

  factory ParkingConfigModel.fromJson(Map<String, dynamic> json) {
    final facilityId =
        (json['facility_id'] ?? json['facilityId'] ?? json['id'])?.toString();
    final facilityName =
        (json['facility_name'] ?? json['facilityName'] ?? json['name'])
            ?.toString();
    final facilityDesc = (json['facility_desc'] ??
            json['facilityDesc'] ??
            json['description'] ??
            json['desc'])
        ?.toString();

    dynamic rawLots =
        json['lots'] ?? json['Lots'] ?? json['lot_list'] ?? json['lotList'];
    if (rawLots is String && rawLots.isNotEmpty) {
      try {
        rawLots = jsonDecode(rawLots);
      } catch (_) {}
    }

    List<ParkingLot> parsedLots = [];
    if (rawLots is List) {
      for (var item in rawLots) {
        if (item is Map<String, dynamic>) {
          parsedLots.add(ParkingLot.fromJson(item));
        } else if (item is Map) {
          parsedLots.add(ParkingLot.fromJson(Map<String, dynamic>.from(item)));
        } else if (item != null) {
          parsedLots.add(
            ParkingLot(lot_id: item.toString(), lot_name: item.toString()),
          );
        }
      }
    }

    // Map top-level Facility directly as an active Lot if nested sub-lots are empty
    if (parsedLots.isEmpty && facilityId != null && facilityId.isNotEmpty) {
      parsedLots.add(
        ParkingLot(
          lot_id: facilityId,
          lot_name: facilityName ?? 'Lot',
        ),
      );
    }

    return ParkingConfigModel(
      facility_id: facilityId,
      facility_name: facilityName,
      facility_desc: facilityDesc,
      lots: parsedLots,
    );
  }

  Map<String, dynamic> toJson() => _$ParkingConfigModelToJson(this);
}

@JsonSerializable()
class ParkingLot {
  final String? lot_id;
  final String? lot_name;

  ParkingLot({
    required this.lot_id,
    required this.lot_name,
  });

  factory ParkingLot.fromJson(Map<String, dynamic> json) {
    final id = (json['lot_id'] ??
            json['lotId'] ??
            json['id'] ??
            json['lot_code'] ??
            json['code'])
        ?.toString();
    final name = (json['lot_name'] ??
            json['lotName'] ??
            json['name'] ??
            json['lot_desc'] ??
            json['description'] ??
            id)
        ?.toString();
    return ParkingLot(
      lot_id: id,
      lot_name: name,
    );
  }

  Map<String, dynamic> toJson() => _$ParkingLotToJson(this);
}
