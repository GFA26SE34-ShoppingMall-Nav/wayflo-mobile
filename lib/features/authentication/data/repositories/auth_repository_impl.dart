import 'dart:async';

import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/error_mapper.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:wayflo_mobile/features/authentication/data/models/auth_session_model.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/auth_session.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/pending_registration.dart';
import 'package:wayflo_mobile/features/authentication/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl(
    this._remoteDataSource,
    this._tokenStorage, {
    this.onSignedIn,
    this.beforeSignOut,
  });

  final AuthRemoteDataSource _remoteDataSource;
  final TokenStorage _tokenStorage;
  final Future<void> Function()? onSignedIn;
  final Future<void> Function()? beforeSignOut;

  @override
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  }) async {
    return _authenticate(
      () => _remoteDataSource.login(email: email, password: password),
    );
  }

  @override
  Future<Result<AuthSession>> googleLogin({required String idToken}) {
    return _authenticate(
      () => _remoteDataSource.googleLogin(idToken: idToken),
      loginMethod: 'google',
    );
  }

  @override
  Future<Result<PendingRegistration>> registerVisitor({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? dateOfBirth,
    String? gender,
    String? routeMode,
    String? visitorId,
  }) async {
    try {
      final model = await _remoteDataSource.registerVisitor(
        email: email,
        password: password,
        fullName: fullName,
        phone: phone,
        dateOfBirth: dateOfBirth,
        gender: gender,
        routeMode: routeMode,
        visitorId: visitorId,
      );
      return Success(model.toEntity());
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }

  @override
  Future<Result<AuthSession>> verifyEmail({
    required String email,
    required String token,
  }) {
    return _authenticate(
      () => _remoteDataSource.verifyEmail(email: email, token: token),
    );
  }

  @override
  Future<Result<void>> resendVerification({required String email}) {
    return _runOperation(
      () => _remoteDataSource.resendVerification(email: email),
    );
  }

  @override
  Future<Result<void>> forgotPassword({required String email}) {
    return _runOperation(() => _remoteDataSource.forgotPassword(email: email));
  }

  @override
  Future<Result<void>> verifyResetOtp({
    required String email,
    required String token,
  }) {
    return _runOperation(
      () => _remoteDataSource.verifyResetOtp(email: email, token: token),
    );
  }

  @override
  Future<Result<void>> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) {
    return _runOperation(
      () => _remoteDataSource.resetPassword(
        email: email,
        token: token,
        newPassword: newPassword,
      ),
    );
  }

  @override
  Future<Result<void>> logout() async {
    try {
      await beforeSignOut?.call();
      final refresh = await _tokenStorage.readRefreshToken();
      if (refresh != null && refresh.isNotEmpty) {
        await _remoteDataSource.logout(refreshToken: refresh);
      }
    } on Object {
      // Ignore server-side errors — we always sign out locally.
    } finally {
      await _tokenStorage.clear();
    }
    return const Success<void>(null);
  }

  Future<Result<AuthSession>> _authenticate(
    Future<AuthSessionModel> Function() request, {
    String loginMethod = 'email',
  }) async {
    try {
      final model = await request();
      final session = model.toEntity();
      if (session.user.role != 'VISITOR') {
        throw const UnauthorizedException(
          'Ứng dụng WayFlo chỉ hỗ trợ tài khoản khách tham quan.',
        );
      }

      if (session.accessToken.isEmpty || session.refreshToken.isEmpty) {
        throw const ServerException(
          'Phản hồi xác thực không chứa đầy đủ token.',
        );
      }

      await _tokenStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      await _tokenStorage.saveLoginMethod(loginMethod);
      final setup = onSignedIn;
      if (setup != null) unawaited(setup());

      return Success(session);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }

  Future<Result<void>> _runOperation(Future<void> Function() operation) async {
    try {
      await operation();
      return const Success<void>(null);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }
}
