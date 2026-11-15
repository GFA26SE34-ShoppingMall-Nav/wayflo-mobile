import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';

abstract class ProfileRepository {
  Future<Result<UserAccount>> getProfile();

  Future<Result<UserAccount>> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? address,
  });

  Future<Result<String?>> uploadAvatar(String filePath);

  Future<Result<void>> deleteAvatar();
}
