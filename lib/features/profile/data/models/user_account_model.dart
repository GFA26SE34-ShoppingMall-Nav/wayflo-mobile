import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';

class UserAccountModel extends UserAccount {
  const UserAccountModel({
    required super.id,
    required super.email,
    required super.fullName,
    super.phoneNumber,
    super.avatarUrl,
    super.address,
    super.role,
    super.buildingId,
  });

  factory UserAccountModel.fromJson(Map<String, dynamic> json) {
    return UserAccountModel(
      id: (json['id'] as String?) ?? (json['accountId'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      fullName:
          (json['fullName'] as String?) ?? (json['name'] as String?) ?? '',
      phoneNumber:
          (json['phoneNumber'] as String?) ?? (json['phone'] as String?),
      avatarUrl: json['avatarUrl'] as String?,
      address: json['address'] as String?,
      role: json['role'] as String?,
      buildingId: json['buildingId'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'fullName': fullName,
      'phoneNumber': phoneNumber,
      'avatarUrl': avatarUrl,
      'address': address,
      'role': role,
      'buildingId': buildingId,
    };
  }
}
