import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore_x.dart';
import '../domain/appointment.dart';

class FirestoreAppointmentRepository implements AppointmentRepository {
  FirestoreAppointmentRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Json> get _col => _db.collection('appointments');
  DocumentReference<Json> _slot(Appointment a) => _db
      .collection('dietitians')
      .doc(a.dietitianId)
      .collection('slots')
      .doc(a.slotKey);

  @override
  Stream<List<Appointment>> watchFor(String uid, {required bool asDietitian}) =>
      _col
          .where(asDietitian ? 'dietitianId' : 'clientId', isEqualTo: uid)
          .watchAs((id, d) => Appointment(
                id: id,
                dietitianId: d.str('dietitianId'),
                clientId: d.str('clientId'),
                dietitianName: d.str('dietitianName'),
                clientName: d.str('clientName'),
                start: d.date('start'),
                online: d.flag('online', true),
                link: d.str('link'),
                status: AppointmentStatus.values.byName(d.str('status')),
              ))
          .map((l) => l..sort((a, b) => a.start.compareTo(b.start)));

  /// The batch fails if the slot exists: rules allow `create` but not `update`.
  @override
  Future<void> book(Appointment a) async {
    final batch = _db.batch()
      ..set(_slot(a), {'clientId': a.clientId})
      ..set(_col.doc(), {
        'dietitianId': a.dietitianId,
        'clientId': a.clientId,
        'dietitianName': a.dietitianName,
        'clientName': a.clientName,
        'start': Timestamp.fromDate(a.start),
        'slot': a.slotKey,
        'online': a.online,
        'link': a.link,
        'status': a.status.name,
      });
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') throw SlotTakenException();
      rethrow;
    }
  }

  @override
  Future<void> setStatus(Appointment a, AppointmentStatus status,
      {String? link}) async {
    final batch = _db.batch()
      ..update(_col.doc(a.id),
          {'status': status.name, if (link != null) 'link': link});
    if (status == AppointmentStatus.cancelled) batch.delete(_slot(a));
    await batch.commit();
  }
}
