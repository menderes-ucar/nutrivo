import '../../auth/domain/auth.dart';

enum ConnectionStatus { pending, active, ended }

class Connection {
  const Connection({
    required this.dietitianId,
    required this.clientId,
    required this.dietitianName,
    required this.clientName,
    required this.status,
    this.intro = '',
    this.lastMessage = '',
    this.lastAt,
    this.unreadDietitian = 0,
    this.unreadClient = 0,
  });

  final String dietitianId, clientId, dietitianName, clientName, intro, lastMessage;
  final ConnectionStatus status;
  final DateTime? lastAt;
  final int unreadDietitian, unreadClient;

  String get id => idFor(dietitianId, clientId);
  static String idFor(String dietitianId, String clientId) =>
      '${dietitianId}_$clientId';

  bool get isActive => status == ConnectionStatus.active;
  String otherId(UserRole me) => me == UserRole.client ? dietitianId : clientId;
  String otherName(UserRole me) =>
      me == UserRole.client ? dietitianName : clientName;
  int unread(UserRole me) =>
      me == UserRole.client ? unreadClient : unreadDietitian;
}

abstract interface class ConnectionRepository {
  Stream<List<Connection>> watchFor(String uid, UserRole role);
  Future<void> request(Connection connection);
  Future<void> setStatus(String id, ConnectionStatus status);
  Future<void> remove(String id);
}
