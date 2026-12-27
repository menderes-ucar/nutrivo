import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore_x.dart';
import '../../auth/domain/auth.dart';
import '../domain/connection.dart';

class FirestoreConnectionRepository implements ConnectionRepository {
  FirestoreConnectionRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Json> get _col => _db.collection('connections');

  @override
  Stream<List<Connection>> watchFor(String uid, UserRole role) => _col
      .where(role == UserRole.client ? 'clientId' : 'dietitianId', isEqualTo: uid)
      .watchAs((_, d) => Connection(
            dietitianId: d.str('dietitianId'),
            clientId: d.str('clientId'),
            dietitianName: d.str('dietitianName'),
            clientName: d.str('clientName'),
            status: ConnectionStatus.values.byName(d.str('status')),
            intro: d.str('intro'),
            lastMessage: d.str('lastMessage'),
            lastAt: (d['lastAt'] as Timestamp?)?.toDate(),
            unreadDietitian: d.integer('unreadDietitian'),
            unreadClient: d.integer('unreadClient'),
          ));

  @override
  Future<void> request(Connection c) => _col.doc(c.id).set({
        'dietitianId': c.dietitianId,
        'clientId': c.clientId,
        'dietitianName': c.dietitianName,
        'clientName': c.clientName,
        'intro': c.intro,
        'status': ConnectionStatus.pending.name,
        'createdAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> setStatus(String id, ConnectionStatus status) =>
      _col.doc(id).update({'status': status.name});

  @override
  Future<void> remove(String id) => _col.doc(id).delete();
}
