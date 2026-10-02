class DemoAccount {
  const DemoAccount({
    required this.fullName,
    required this.email,
    required this.password,
  });

  final String fullName;
  final String email;
  final String password;
}

abstract final class DemoAccounts {
  static const visitor = DemoAccount(
    fullName: 'Nhật Huy',
    email: 'huytnse180369@gmail.com',
    password: '123123123',
  );

  static DemoAccount? authenticate({
    required String email,
    required String password,
  }) {
    final normalizedEmail = email.trim().toLowerCase();

    if (normalizedEmail == visitor.email && password == visitor.password) {
      return visitor;
    }

    return null;
  }
}
