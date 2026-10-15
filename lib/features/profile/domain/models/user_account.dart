class UserAccount {
  final String id;
  final String email;
  final String fullName;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? address;
  final String? role;
  final String? buildingId;
  /// Trả về `true` khi backend yêu cầu staff phải đổi mật khẩu tạm.
  final bool mustChangePassword;

  const UserAccount({
    required this.id,
    required this.email,
    required this.fullName,
    this.phoneNumber,
    this.avatarUrl,
    this.address,
    this.role,
    this.buildingId,
    this.mustChangePassword = false,
  });

  UserAccount copyWith({
    String? id,
    String? email,
    String? fullName,
    String? phoneNumber,
    String? avatarUrl,
    String? address,
    bool? mustChangePassword,
  }) {
    return UserAccount(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      address: address ?? this.address,
      role: role,
      buildingId: buildingId,
      mustChangePassword: mustChangePassword ?? this.mustChangePassword,
    );
  }
}
