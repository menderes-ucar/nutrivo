enum AppointmentStatus { requested, confirmed, cancelled, completed }

class Appointment {
  const Appointment({
    this.id = '',
    required this.dietitianId,
    required this.clientId,
    required this.dietitianName,
    required this.clientName,
    required this.start,
    required this.online,
    this.link = '',
    this.status = AppointmentStatus.requested,
  });
  final String id, dietitianId, clientId, dietitianName, clientName, link;
  final DateTime start;
  final bool online;
  final AppointmentStatus status;

  bool get isOpen =>
      status == AppointmentStatus.requested ||
      status == AppointmentStatus.confirmed;

  /// Lock key: one booking per dietitian per half hour, independent of timezone.
  String get slotKey {
    final u = start.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${u.year}${two(u.month)}${two(u.day)}${two(u.hour)}${two(u.minute)}';
  }

  static bool isBookable(DateTime start, DateTime now) =>
      start.isAfter(now) && start.minute % 30 == 0;
}

class SlotTakenException implements Exception {}

abstract interface class AppointmentRepository {
  Stream<List<Appointment>> watchFor(String uid, {required bool asDietitian});
  Future<void> book(Appointment appointment);
  Future<void> setStatus(Appointment appointment, AppointmentStatus status,
      {String? link});
}
