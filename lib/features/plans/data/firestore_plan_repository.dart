import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore_x.dart';
import '../../meals/domain/meal.dart';
import '../domain/plan.dart';

class FirestorePlanRepository implements PlanRepository {
  FirestorePlanRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Json> get _col => _db.collection('plans');

  DietPlan _map(String id, Json d) => DietPlan(
        id: id,
        dietitianId: d.str('dietitianId'),
        clientId: d.str('clientId'),
        title: d.str('title'),
        notes: d.str('notes'),
        startDate: d.date('startDate'),
        days: [
          for (final day in d['days'] as List? ?? const [])
            {
              for (final e in (day as Map).entries)
                MealType.values.byName(e.key as String): e.value as String,
            }
        ],
      );

  Stream<List<DietPlan>> _sorted(Query<Json> q) => q.watchAs(_map).map(
      (list) => list..sort((a, b) => b.startDate.compareTo(a.startDate)));

  @override
  Stream<List<DietPlan>> watchTemplates(String dietitianId) => _sorted(_col
      .where('dietitianId', isEqualTo: dietitianId)
      .where('clientId', isEqualTo: ''));

  @override
  Stream<List<DietPlan>> watchForClient(String clientId, {String? dietitianId}) {
    var q = _col.where('clientId', isEqualTo: clientId);
    if (dietitianId != null) q = q.where('dietitianId', isEqualTo: dietitianId);
    return _sorted(q);
  }

  @override
  Future<void> save(DietPlan p) {
    final ref = p.id.isEmpty ? _col.doc() : _col.doc(p.id);
    return ref.set({
      'dietitianId': p.dietitianId,
      'clientId': p.clientId,
      'title': p.title,
      'notes': p.notes,
      'startDate': Timestamp.fromDate(p.startDate),
      'days': [
        for (final day in p.days)
          {for (final e in day.entries) e.key.name: e.value}
      ],
    });
  }

  @override
  Future<void> delete(String id) => _col.doc(id).delete();
}
