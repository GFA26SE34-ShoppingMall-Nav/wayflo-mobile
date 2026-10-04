class PendingRegistration {
  const PendingRegistration({
    required this.accountId,
    required this.email,
    required this.accountStatus,
    required this.message,
  });

  final String accountId;
  final String email;
  final String accountStatus;
  final String message;
}
