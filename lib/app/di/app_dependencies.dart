import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/core/location/device_location_service.dart';
import 'package:wayflo_mobile/core/network/dio_client.dart';
import 'package:wayflo_mobile/core/storage/location_storage.dart';
import 'package:wayflo_mobile/core/storage/onboarding_storage.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/google_identity_data_source.dart';
import 'package:wayflo_mobile/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/forgot_password_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/google_login_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/login_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/register_visitor_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/resend_verification_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/reset_password_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/verify_email_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/verify_reset_otp_use_case.dart';
import 'package:wayflo_mobile/features/personalization/data/datasources/personalization_remote_data_source.dart';
import 'package:wayflo_mobile/features/personalization/data/repositories/personalization_repository_impl.dart';
import 'package:wayflo_mobile/features/personalization/domain/usecases/get_poi_categories_use_case.dart';
import 'package:wayflo_mobile/features/personalization/domain/usecases/update_preferences_use_case.dart';

abstract final class AppDependencies {
  static final TokenStorage tokenStorage = TokenStorage(
    const FlutterSecureStorage(),
  );

  static final LocationStorage locationStorage = LocationStorage(
    SharedPreferencesAsync(),
  );

  static final OnboardingStorage onboardingStorage = OnboardingStorage(
    SharedPreferencesAsync(),
  );

  static final DeviceLocationService locationService = DeviceLocationService(
    locationStorage,
  );

  static final DioClient dioClient = DioClient(tokenStorage);

  static final AuthRemoteDataSource authRemoteDataSource = AuthRemoteDataSource(
    dioClient.dio,
  );

  static final AuthRepositoryImpl authRepository = AuthRepositoryImpl(
    authRemoteDataSource,
    tokenStorage,
  );

  static final GoogleIdentityDataSource googleIdentityDataSource =
      GoogleIdentityDataSource();

  static final LoginUseCase login = LoginUseCase(authRepository);

  static final GoogleLoginUseCase googleLogin = GoogleLoginUseCase(
    googleIdentityDataSource,
    authRepository,
  );

  static final RegisterVisitorUseCase registerVisitor = RegisterVisitorUseCase(
    authRepository,
  );

  static final VerifyEmailUseCase verifyEmail = VerifyEmailUseCase(
    authRepository,
  );

  static final ResendVerificationUseCase resendVerification =
      ResendVerificationUseCase(authRepository);

  static final ForgotPasswordUseCase forgotPassword = ForgotPasswordUseCase(
    authRepository,
  );

  static final VerifyResetOtpUseCase verifyResetOtp = VerifyResetOtpUseCase(
    authRepository,
  );

  static final ResetPasswordUseCase resetPassword = ResetPasswordUseCase(
    authRepository,
  );

  static final PersonalizationRemoteDataSource personalizationRemoteDataSource =
      PersonalizationRemoteDataSource(dioClient.dio);

  static final PersonalizationRepositoryImpl personalizationRepository =
      PersonalizationRepositoryImpl(personalizationRemoteDataSource);

  static final GetPoiCategoriesUseCase getPoiCategories =
      GetPoiCategoriesUseCase(personalizationRepository);

  static final UpdatePreferencesUseCase updatePreferences =
      UpdatePreferencesUseCase(personalizationRepository);
}
