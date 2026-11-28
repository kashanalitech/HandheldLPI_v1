import 'package:hlpi/data/models/user_entity.dart';

import '../database/dao/user_dao.dart';
import '../database/shared_preference/UserPreference.dart';
import '../networking/api_service.dart';

class AuthRepository {
  final ApiService _apiService;
  final UserDao _userDao;

  AuthRepository(this._apiService, this._userDao);

  Future<String?> login(String email, String password) async {
    try {
      final savedTenant =
          await UserPreference.getString(UserPreference.keyTenantId);
      final tenantId = (savedTenant != null && savedTenant.isNotEmpty)
          ? (int.tryParse(savedTenant) ?? 14)
          : 14;

      final accessToken =
          await _apiService.authenticate(email, password, tenantId);
      if (accessToken.isNotEmpty) {
        final user = UserEntity(username: email, accessToken: accessToken);
        await _userDao.insertUser(user);
        await UserPreference.saveString(UserPreference.keyToken, accessToken);
        await UserPreference.saveString(UserPreference.keyUsername, email);
        await UserPreference.saveBool(UserPreference.keyIsLoggedIn, true);
        return accessToken;
      }
    } catch (e) {
      rethrow;
    }
    return null;
  }
  // Future<dynamic> loginApi(var data) async{
  //   dynamic response = await _apiService.postApi(data, AppUrl.loginApi);
  //   return response ;
  // }

  Future<UserEntity?> getSavedUser() async {
    return await _userDao.getUser();
  }
  void logoutUser() async {
    await _userDao.clearUsers();
    await UserPreference.clearData();
  }
}