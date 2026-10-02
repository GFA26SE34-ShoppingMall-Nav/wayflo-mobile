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
}
