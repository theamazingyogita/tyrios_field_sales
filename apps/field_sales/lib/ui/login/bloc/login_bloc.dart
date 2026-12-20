import 'package:core_network/core_network.dart';
import 'package:equatable/equatable.dart';
import 'package:field_sales/ui/login/data/auth_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'login_event.dart';
part 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  LoginBloc({required AuthRepository authRepository})
    : _authRepository = authRepository,
      super(const LoginState()) {
    on<OnClickLoginEvent>(_mapOnClickLoginEventToState);
  }

  final AuthRepository _authRepository;

  Future<void> _mapOnClickLoginEventToState(
    OnClickLoginEvent event,
    Emitter<LoginState> emit,
  ) async {
    emit(state.copyWith(status: LoginStatus.loading));
    try {
      await _authRepository.login(
        email: event.email.trim(),
        password: event.password,
      );
      emit(state.copyWith(status: LoginStatus.success));
    } on InvalidCredentialsException {
      emit(state.copyWith(status: LoginStatus.invalidCredentials));
    } on ApiError catch (error) {
      final status = error.type == ApiErrorType.connection
          ? LoginStatus.noInternet
          : LoginStatus.failure;
      emit(state.copyWith(status: status));
    } catch (_) {
      emit(state.copyWith(status: LoginStatus.failure));
    }
  }
}
