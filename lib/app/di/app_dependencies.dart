import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/core/location/device_location_service.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';
import 'package:wayflo_mobile/core/network/dio_client.dart';
import 'package:wayflo_mobile/core/storage/location_storage.dart';
import 'package:wayflo_mobile/core/storage/onboarding_storage.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/google_identity_data_source.dart';
import 'package:wayflo_mobile/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:wayflo_mobile/features/authentication/data/session_restorer.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/forgot_password_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/google_login_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/login_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/logout_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/register_visitor_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/resend_verification_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/reset_password_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/verify_email_use_case.dart';
import 'package:wayflo_mobile/features/authentication/domain/usecases/verify_reset_otp_use_case.dart';
import 'package:wayflo_mobile/features/blocks/data/datasources/block_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/start_point/data/start_point_remote_data_source.dart'
    as qr_start;
import 'package:wayflo_mobile/features/personalization/data/datasources/personalization_remote_data_source.dart';
import 'package:wayflo_mobile/features/personalization/data/repositories/personalization_repository_impl.dart';
import 'package:wayflo_mobile/features/personalization/domain/usecases/get_personalization_options_use_case.dart';
import 'package:wayflo_mobile/features/personalization/domain/usecases/get_poi_categories_use_case.dart';
import 'package:wayflo_mobile/features/personalization/domain/usecases/get_user_preferences_use_case.dart';
import 'package:wayflo_mobile/features/personalization/domain/usecases/update_preferences_use_case.dart';
import 'package:wayflo_mobile/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/navigation_log_source.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/notifications/data/android_push_notifications.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_attribution.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:wayflo_mobile/features/profile/domain/usecases/delete_avatar_use_case.dart';
import 'package:wayflo_mobile/features/profile/domain/usecases/get_profile_use_case.dart';
import 'package:wayflo_mobile/features/profile/domain/usecases/update_profile_use_case.dart';
import 'package:wayflo_mobile/features/profile/domain/usecases/upload_avatar_use_case.dart';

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

  static final GoongDirectionsService directionsService =
      GoongDirectionsService();

  static final DioClient dioClient = DioClient(tokenStorage);

  static final BuildingRemoteDataSource buildingRemoteDataSource =
      BuildingRemoteDataSource(dioClient.dio);

  static final BuildingMapRemoteDataSource buildingMapRemoteDataSource =
      BuildingMapRemoteDataSource(dioClient.dio);

  static final RouteRemoteDataSource routeRemoteDataSource =
      RouteRemoteDataSource(dioClient.dio);

  static final qr_start.StartPointRemoteDataSource startPointRemoteDataSource =
      qr_start.StartPointRemoteDataSource(dioClient.dio);

  static final BlockRemoteDataSource blockRemoteDataSource =
      BlockRemoteDataSource(dioClient.dio);

  static final SearchSource searchSource = ApiSearchSource(dioClient.dio);

  static final NavigationLogSource navigationLogSource = ApiNavigationLogSource(
    dioClient.dio,
  );

  /// The chat assistant, reached through the backend like everything else.
  static AssistantSource assistant = ApiAssistantSource(dioClient.dio);

  /// The visitor's saved buildings and POIs, kept on their account.
  static FavoritesSource favorites = ApiFavoritesSource(dioClient.dio);
  static IncidentSource incidents = ApiIncidentSource(dioClient.dio);
  static ReviewSource reviews = ApiReviewSource(dioClient.dio);
  static NotificationSource notifications = ApiNotificationSource(
    dioClient.dio,
  );
  static final androidPush = AndroidPushNotifications(
    () => notifications,
    resolveLogo: (data) async {
      if (data['targetType'] != 'REVIEW') return null;
      final id = data['targetId']?.toString();
      if (id == null || id.isEmpty) return null;
      final review = await reviews.detail(id);
      final reply = review['reply'];
      if (reply is! Map || reply['by'] != 'STORE') return null;
      final poiId = review['poiId']?.toString();
      final buildingId = review['buildingId']?.toString();
      if (poiId == null ||
          poiId.isEmpty ||
          buildingId == null ||
          buildingId.isEmpty) {
        return null;
      }
      final source = VisitorPoiSource(dioClient.dio);
      final poi = await source.detail(
        VisitorPoi(
          id: poiId,
          name: review['poiName']?.toString() ?? '',
          buildingId: buildingId,
        ),
      );
      return source.logoFor(poi);
    },
  );
  static final qr_start.StartPointRemoteDataSource startPoints =
      qr_start.StartPointRemoteDataSource(dioClient.dio);
  static RecommendationSource recommendations = ApiRecommendationSource(
    dioClient.dio,
    locate: locationService.lastKnownLocation,
  );

  static final RecommendationAttribution recommendationAttribution =
      RecommendationAttribution();

  /// The version of the blocks in force on a building's map; it changes when one starts, ends or is lifted.
  static Future<String?> blocksVersion(String buildingId) async =>
      (await blockRemoteDataSource.mapBlocks(buildingId)).version;

  static final AuthRemoteDataSource authRemoteDataSource = AuthRemoteDataSource(
    dioClient.dio,
  );

  static final AuthRepositoryImpl authRepository = AuthRepositoryImpl(
    authRemoteDataSource,
    tokenStorage,
    onSignedIn: androidPush.start,
    beforeSignOut: androidPush.stop,
  );

  static final GoogleIdentityDataSource googleIdentityDataSource =
      GoogleIdentityDataSource();

  static final SessionRestorer sessionRestorer = SessionRestorer(
    dioClient.dio,
    tokenStorage,
  );

  static final LoginUseCase login = LoginUseCase(authRepository);

  static final LogoutUseCase logout = LogoutUseCase(authRepository);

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

  static final GetUserPreferencesUseCase getUserPreferences =
      GetUserPreferencesUseCase(personalizationRepository);

  static final GetPersonalizationOptionsUseCase getPersonalizationOptions =
      GetPersonalizationOptionsUseCase(personalizationRepository);

  static final UpdatePreferencesUseCase updatePreferences =
      UpdatePreferencesUseCase(personalizationRepository);

  static final ProfileRemoteDataSource profileRemoteDataSource =
      ProfileRemoteDataSource(dioClient.dio);

  static final ProfileRepositoryImpl profileRepository = ProfileRepositoryImpl(
    profileRemoteDataSource,
  );

  static final GetProfileUseCase getProfile = GetProfileUseCase(
    profileRepository,
  );

  static final UpdateProfileUseCase updateProfile = UpdateProfileUseCase(
    profileRepository,
  );

  static final UploadAvatarUseCase uploadAvatar = UploadAvatarUseCase(
    profileRepository,
  );

  static final DeleteAvatarUseCase deleteAvatar = DeleteAvatarUseCase(
    profileRepository,
  );
}
