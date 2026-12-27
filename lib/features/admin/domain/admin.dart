import '../../moderation/domain/moderation.dart';

class ManagedUser {
  const ManagedUser(
      {required this.id, required this.name, required this.email, required this.role, required this.banned});
  final String id, name, email, role;
  final bool banned;
}

abstract interface class AdminRepository {
  Stream<List<Report>> watchOpenReports();
  Future<void> resolveReport(String id);
  Stream<List<ManagedUser>> watchUsers();
  Future<void> setBanned(String uid, bool banned);
  Stream<List<({String id, String name, String documentPath})>> watchPending();
  Future<String> documentUrl(String path);
  Future<void> setVerification(String dietitianId, bool approved);
}
