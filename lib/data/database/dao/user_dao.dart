import 'package:floor/floor.dart';
import '../../models/user_entity.dart';

@dao
abstract class UserDao {
  @Query('SELECT * FROM users LIMIT 1')
  Future<UserEntity?> getUser();

  @Insert(onConflict: OnConflictStrategy.replace)
  Future<void> insertUser(UserEntity user);

  @Query('DELETE FROM users')
  Future<void> clearUsers();
}
