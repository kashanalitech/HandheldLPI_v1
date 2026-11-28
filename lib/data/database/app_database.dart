import 'package:floor/floor.dart';
import 'package:hlpi/data/database/dao/parking_dao.dart';
import 'package:hlpi/data/models/scan_object.dart';
import 'dart:async';
import 'package:sqflite/sqflite.dart' as sqflite;
import '../models/converter.dart';
import '../models/parking_config_model.dart';
import '../models/user_entity.dart';
import 'dao/ScanObjectDao.dart';
import 'dao/user_dao.dart';
part 'app_database.g.dart';

@Database(version: 3, entities: [UserEntity, ParkingConfigModel, ScanObject])
abstract class AppDatabase extends FloorDatabase {
  UserDao get userDao;
  ParkingDao get parkingDao;
  ScanObjectDao get scanObjectDao;
}