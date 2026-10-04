import 'package:wayflo_mobile/features/authentication/domain/entities/pending_registration.dart';

class PendingRegistrationModel {
  const PendingRegistrationModel({
    required this.accountId,
    required this.email,
    required this.accountStatus,
    required this.message,
  });

  final String accountId;
  final String email;
  final String accountStatus;
  final String message;

  factory PendingRegistrationModel.fromJson(Map<String, dynamic> json) {
    final accountId = json['accountId']?.toString() ?? '';
    final email = json['email']?.toString() ?? '';
    final accountStatus = json['accountStatus']?.toString() ?? '';
    final message = json['message']?.toString() ?? '';

    if (accountId.isEmpty ||
        email.isEmpty ||
        accountStatus.isEmpty ||
        message.isEmpty) {
      throw const FormatException('Invalid pending registration response');
    }

    return PendingRegistrationModel(
      accountId: accountId,
      email: email,
      accountStatus: accountStatus,
      message: message,
    );
  }

  PendingRegistration toEntity() {
    return PendingRegistration(
      accountId: accountId,
      email: email,
      accountStatus: accountStatus,
      message: message,
    );
  }
}
