import 'package:floor/floor.dart';

@Entity(tableName: 'users')
class UserEntity {
  @PrimaryKey(autoGenerate: true)
  final int? id;
  final String username;
  final String accessToken;

  UserEntity({this.id, required this.username, required this.accessToken});
}