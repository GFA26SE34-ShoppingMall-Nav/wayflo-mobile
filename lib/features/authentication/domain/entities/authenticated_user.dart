class AuthenticatedUser {
  const AuthenticatedUser({
    required this.accountId,
    required this.email,
    required this.fullName,
    required this.role,
    required this.accountStatus,
  });

  final String accountId;
  final String email;
  final String fullName;
  final String role;
  final String accountStatus;

  AuthenticatedUser copyWith({
    String? accountId,
    String? email,
    String? fullName,
    String? role,
    String? accountStatus,
  }) {
    return AuthenticatedUser(
      accountId: accountId ?? this.accountId,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      accountStatus: accountStatus ?? this.accountStatus,
    );
  }
}
