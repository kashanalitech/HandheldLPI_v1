import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:hlpi/data/models/parking_config_model.dart';

void main() {
  group('ParkingConfigModel and ParkingLot Real API Deserialization Tests', () {
    test('Correctly parses standard API response with snake_case and lots', () {
      final json = {
        'facility_id': 'fac_100',
        'facility_name': 'Downtown Deck',
        'facility_desc': 'Central parking structure',
        'lots': [
          {'lot_id': 'lot_100_a', 'lot_name': 'Level 1 North'},
          {'lot_id': 'lot_100_b', 'lot_name': 'Level 2 South'},
        ]
      };

      final facility = ParkingConfigModel.fromJson(json);

      expect(facility.facility_id, 'fac_100');
      expect(facility.facility_name, 'Downtown Deck');
      expect(facility.facility_desc, 'Central parking structure');
      expect(facility.lots.length, 2);
      expect(facility.lots[0].lot_id, 'lot_100_a');
      expect(facility.lots[0].lot_name, 'Level 1 North');
      expect(facility.lots[1].lot_id, 'lot_100_b');
      expect(facility.lots[1].lot_name, 'Level 2 South');
    });

    test('Correctly handles integer IDs and camelCase field names from backend', () {
      final json = {
        'facilityId': 42,
        'facilityName': 'Airport Parking Center',
        'facilityDesc': 'Terminal garage',
        'lots': [
          {'lotId': 101, 'lotName': 'Terminal 1 Short Term'},
          {'id': 102, 'name': 'Terminal 2 Long Term'},
        ]
      };

      final facility = ParkingConfigModel.fromJson(json);

      expect(facility.facility_id, '42');
      expect(facility.facility_name, 'Airport Parking Center');
      expect(facility.lots.length, 2);
      expect(facility.lots[0].lot_id, '101');
      expect(facility.lots[0].lot_name, 'Terminal 1 Short Term');
      expect(facility.lots[1].lot_id, '102');
      expect(facility.lots[1].lot_name, 'Terminal 2 Long Term');
    });

    test('Correctly parses lots when passed as encoded JSON string (SQLite format)', () {
      final json = {
        'facility_id': 'fac_sqlite',
        'facility_name': 'West Lot',
        'facility_desc': 'Open lot',
        'lots': jsonEncode([
          {'lot_id': 'lot_w1', 'lot_name': 'Section West'},
        ])
      };

      final facility = ParkingConfigModel.fromJson(json);

      expect(facility.lots.length, 1);
      expect(facility.lots[0].lot_id, 'lot_w1');
      expect(facility.lots[0].lot_name, 'Section West');
    });

    test('Automatically maps parent Facility as primary Lot when lots is empty or null', () {
      final json = {
        'facility_id':
            'b18d73de-1bf8-4e0c-a65d-31403b192bc9_20251028060113459',
        'facility_name': 'Lot 39',
        'facility_desc': null,
        'lots': []
      };

      final facility = ParkingConfigModel.fromJson(json);

      expect(facility.lots.length, 1);
      expect(facility.lots[0].lot_id,
          'b18d73de-1bf8-4e0c-a65d-31403b192bc9_20251028060113459');
      expect(facility.lots[0].lot_name, 'Lot 39');
    });

    test('toJson serializes correctly for DB and serialization', () {
      final model = ParkingConfigModel(
        facility_id: 'fac_1',
        facility_name: 'Main Facility',
        facility_desc: 'Description',
        lots: [
          ParkingLot(lot_id: 'l1', lot_name: 'Lot One'),
        ],
      );

      final json = model.toJson();
      expect(json['facility_id'], 'fac_1');
      expect(json['facility_name'], 'Main Facility');
      expect(json['lots'], isA<List>());
      expect((json['lots'] as List<ParkingLot>).first.lot_id, 'l1');
    });
  });
}
