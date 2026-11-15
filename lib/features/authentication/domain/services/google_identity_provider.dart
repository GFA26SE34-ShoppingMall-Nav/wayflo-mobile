import 'package:wayflo_mobile/core/utils/result.dart';

abstract interface class GoogleIdentityProvider {
  Future<Result<String>> getIdToken();
}
