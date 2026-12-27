enum UserRole { client, dietitian }

class Account {
  const Account({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    this.banned = false,
    this.motivation = true,
    this.reminders = true,
  });

  final String id, name, email;
  final UserRole role;
  final bool banned, motivation, reminders;
}

class WrongRoleException implements Exception {}

class Session {
  const Session({required this.uid, required this.isAdmin});
  final String uid;
  final bool isAdmin;
}

abstract interface class AuthRepository {
  Stream<Session?> watchSession();
  Stream<Account?> watchAccount(String uid);
  Future<void> signIn(String email, String password, UserRole role);
  Future<void> register(String name, String email, String password, UserRole role);
  Future<void> resetPassword(String email);
  Future<void> updatePreferences(String uid, Map<String, Object> values);
  Future<void> signOut();
  Future<void> deleteAccount();
}
