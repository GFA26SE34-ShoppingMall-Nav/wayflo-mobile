import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:wayflo_mobile/core/constants/google_auth_config.dart';
import 'package:wayflo_mobile/core/errors/failure.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/services/google_identity_provider.dart';

class GoogleIdentityDataSource implements GoogleIdentityProvider {
  GoogleIdentityDataSource([GoogleSignIn? googleSignIn])
    : _googleSignIn =
          googleSignIn ??
          GoogleSignIn(
            clientId: GoogleAuthConfig.serverClientId,
            serverClientId: GoogleAuthConfig.serverClientId,
          );

  final GoogleSignIn _googleSignIn;

  @override
  Future<Result<String>> getIdToken() async {
    debugPrint('[GoogleSignIn] clientId=${GoogleAuthConfig.serverClientId}');
    debugPrint('[GoogleSignIn] kIsWeb=$kIsWeb');
    try {
      try {
        await _googleSignIn.signOut();
      } catch (e) {
        debugPrint('[GoogleSignIn] signOut ignored: $e');
      }

      debugPrint('[GoogleSignIn] calling signIn()...');
      final account = await _googleSignIn.signIn();
      debugPrint('[GoogleSignIn] signIn returned: $account');

      if (account == null) {
        return const ResultFailure<String>(
          ServerFailure('Bạn đã hủy đăng nhập với Google.'),
        );
      }

      final authentication = await account.authentication;
      final idToken = authentication.idToken?.trim() ?? '';
      debugPrint('[GoogleSignIn] idToken length=${idToken.length}');

      if (idToken.isEmpty) {
        return const ResultFailure<String>(
          ServerFailure('Google không trả về mã xác thực. Vui lòng thử lại.'),
        );
      }

      return Success(idToken);
    } on PlatformException catch (error, stackTrace) {
      debugPrint(
        '[GoogleSignIn] PlatformException code=${error.code}; '
        'message=${error.message}; details=${error.details}',
      );
      debugPrintStack(stackTrace: stackTrace);
      return ResultFailure<String>(
        ServerFailure(_messageForGoogleError(error)),
      );
    } on Object catch (error, stackTrace) {
      debugPrint(
        '[GoogleSignIn] unexpected ${error.runtimeType}: $error',
      );
      debugPrintStack(stackTrace: stackTrace);
      return const ResultFailure<String>(
        ServerFailure('Không thể đăng nhập với Google. Vui lòng thử lại.'),
      );
    }
  }

  String _messageForGoogleError(PlatformException error) {
    return switch (error.code) {
      GoogleSignIn.kSignInCanceledError =>
        'Bạn đã hủy đăng nhập với Google.',
      GoogleSignIn.kNetworkError =>
        'Không thể kết nối Google. Vui lòng kiểm tra Internet.',
      GoogleSignIn.kSignInRequiredError =>
        'Vui lòng chọn tài khoản Google để tiếp tục.',
      GoogleSignIn.kSignInFailedError =>
        'Google Sign-In chưa được cấu hình đúng cho ứng dụng.',
      _ => 'Không thể đăng nhập với Google. Vui lòng thử lại.',
    };
  }
}
