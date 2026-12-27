import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/firestore_x.dart';
import '../domain/meal.dart';

class FirestoreMealRepository implements MealRepository {
  FirestoreMealRepository(this._db, this._storage);
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  CollectionReference<Json> get _col => _db.collection('meals');
  DocumentReference<Json> _day(String clientId, String day) =>
      _db.collection('clients').doc(clientId).collection('days').doc(day);

  @override
  Stream<List<Meal>> watchDay(String clientId, String day) => _col
      .where('clientId', isEqualTo: clientId)
      .where('day', isEqualTo: day)
      .watchAs((id, d) => Meal(
            id: id,
            clientId: clientId,
            day: day,
            type: MealType.values.byName(d.str('type')),
            text: d.str('text'),
            photoUrl: d.str('photoUrl'),
            feedback: d.str('feedback'),
          ))
      .map((l) => l..sort((a, b) => a.type.index.compareTo(b.type.index)));

  @override
  Stream<Set<String>> watchLoggedDays(String clientId, String sinceDay) => _col
      .where('clientId', isEqualTo: clientId)
      .where('day', isGreaterThanOrEqualTo: sinceDay)
      .watchAs((_, d) => d.str('day'))
      .map((l) => l.toSet());

  @override
  Future<void> add(Meal meal, {Uint8List? photo}) async {
    final ref = _col.doc();
    var url = '';
    if (photo != null) {
      final file = _storage.ref('meals/${meal.clientId}/${ref.id}.jpg');
      await file.putData(photo, SettableMetadata(contentType: 'image/jpeg'));
      url = await file.getDownloadURL();
    }
    await ref.set({
      'clientId': meal.clientId,
      'day': meal.day,
      'type': meal.type.name,
      'text': meal.text,
      'photoUrl': url,
      'feedback': '',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> delete(String id) => _col.doc(id).delete();

  @override
  Future<void> setFeedback(String id, String feedback) =>
      _col.doc(id).update({'feedback': feedback});

  @override
  Stream<int> watchWater(String clientId, String day) =>
      _day(clientId, day).snapshots().map((s) => s.data()?.integer('water') ?? 0);

  @override
  Future<void> setWater(String clientId, String day, int glasses) =>
      _day(clientId, day).set({'water': glasses}, SetOptions(merge: true));
}
