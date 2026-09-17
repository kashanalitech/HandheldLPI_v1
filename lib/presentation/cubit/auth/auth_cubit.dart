import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../data/repositories/auth_repository.dart';
import 'AuthState.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthRepository authRepository;

  AuthCubit(this.authRepository) : super(AuthInitial());

  Future<void> login(String usernameOrEmail, String password) async {
    emit(AuthLoading());
    try {
      final accessToken = await authRepository.login(usernameOrEmail, password);
      emit(AuthSuccess(accessToken!));
    } catch (error) {
      emit(AuthFailure(error.toString()));
    }
  }
}