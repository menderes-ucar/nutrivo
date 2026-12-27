import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/firestore_x.dart';
import '../../moderation/domain/moderation.dart';
import '../domain/admin.dart';

class FirestoreAdminRepository implements AdminRepository {
  FirestoreAdminRepository(this._db, this._storage, this._functions);
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;
  final FirebaseFunctions _functions;

  @override
  Stream<List<Report>> watchOpenReports() => _db
      .collection('reports')
      .where('status', isEqualTo: 'open')
      .limit(100)
      .watchAs((id, d) => Report(
            id: id,
            reporterId: d.str('reporterId'),
            targetId: d.str('targetId'),
            targetName: d.str('targetName'),
            reason: ReportReason.values.byName(d.str('reason')),
            details: d.str('details'),
            evidence: d.str('evidence'),
          ));

  @override
  Future<void> resolveReport(String id) =>
      _db.collection('reports').doc(id).update({'status': 'resolved'});

  @override
  Stream<List<ManagedUser>> watchUsers() => _db
      .collection('users')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .watchAs((id, d) => ManagedUser(
            id: id,
            name: d.str('name'),
            email: d.str('email'),
            role: d.str('role'),
            banned: d.flag('banned'),
          ));

  /// Banning disables the Auth account, so it has to run on the server.
  @override
  Future<void> setBanned(String uid, bool banned) => _functions
      .httpsCallable('setBanned')
      .call<void>({'uid': uid, 'banned': banned});

  @override
  Stream<List<({String id, String name, String documentPath})>> watchPending() =>
      _db
          .collection('dietitians')
          .where('verification', isEqualTo: 'pending')
          .limit(100)
          .watchAs((id, d) =>
              (id: id, name: d.str('name'), documentPath: d.str('documentPath')));

  @override
  Future<String> documentUrl(String path) => _storage.ref(path).getDownloadURL();

  @override
  Future<void> setVerification(String dietitianId, bool approved) => _db
      .collection('dietitians')
      .doc(dietitianId)
      .update({'verification': approved ? 'approved' : 'rejected'});
}
