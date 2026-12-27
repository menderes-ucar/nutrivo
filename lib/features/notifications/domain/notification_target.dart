import '../../auth/domain/auth.dart';

/// Where a tapped notification should take the user. [type] matches the message
/// keys in `functions/src/messages.ts`.
enum TargetKind { tab, chat, clientDetail, appointments }

class NotificationTarget {
  const NotificationTarget(this.kind, {this.tab = 0, this.connectionId = ''});
  final TargetKind kind;
  final int tab;
  final String connectionId;

  static NotificationTarget resolve(Map<String, dynamic> data, UserRole role) {
    final type = data['type'] as String? ?? '';
    final id = data['connectionId'] as String? ?? '';
    final isClient = role == UserRole.client;
    if (type == 'message' && id.isNotEmpty) {
      return NotificationTarget(TargetKind.chat, connectionId: id);
    }
    if (type == 'meal' && !isClient && id.isNotEmpty) {
      return NotificationTarget(TargetKind.clientDetail, connectionId: id);
    }
    if (type.startsWith('appt')) {
      // Dietitians have an appointments tab; clients get a pushed screen.
      return isClient
          ? const NotificationTarget(TargetKind.appointments)
          : const NotificationTarget(TargetKind.tab, tab: 2);
    }
    final tab = switch (type) {
      'accepted' when isClient => 3,
      'feedback' || 'lunch' when isClient => 1,
      _ => 0,
    };
    return NotificationTarget(TargetKind.tab, tab: tab);
  }
}
