import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/firestore_x.dart';
import '../domain/profile.dart';

class FirestoreDietitianRepository implements DietitianRepository {
  FirestoreDietitianRepository(this._db, this._storage);
  final FirebaseFirestore _db;
  final FirebaseStorage _storage;

  CollectionReference<Json> get _col => _db.collection('dietitians');

  DietitianProfile _map(String id, Json d) => DietitianProfile(
        id: id,
        name: d.str('name'),
        title: d.str('title'),
        bio: d.str('bio'),
        city: d.str('city'),
        phone: d.str('phone'),
        showPhone: d.flag('showPhone'),
        photoUrl: d.str('photoUrl'),
        documentPath: d.str('documentPath'),
        education: d.strings('education'),
        certificates: d.strings('certificates'),
        specialties: d.strings('specialties'),
        languages: d.strings('languages'),
        experienceYears: d.integer('experienceYears'),
        accepting: d.flag('accepting', true),
        verification: Verification.values.byName(d['verification'] ?? 'pending'),
        ratingSum: d.integer('ratingSum'),
        ratingCount: d.integer('ratingCount'),
        inviteCode: d.str('inviteCode'),
      );

  @override
  Stream<DietitianProfile?> watch(String id) => _col.doc(id).snapshots().map(
      (s) => s.exists ? _map(id, s.data()!) : null);

  @override
  Stream<List<DietitianProfile>> watchListed() => _col
      .where('verification', isEqualTo: 'approved')
      .limit(200)
      .watchAs(_map);

  @override
  Future<DietitianProfile?> findByCode(String code) async {
    final s = await _col
        .where('inviteCode', isEqualTo: code.trim().toUpperCase())
        .where('verification', isEqualTo: 'approved')
        .limit(1)
        .get();
    return s.docs.isEmpty ? null : _map(s.docs.first.id, s.docs.first.data());
  }

  /// Verification, rating and invite code are server-owned and never written here.
  @override
  Future<void> save(DietitianProfile p) => _col.doc(p.id).update({
        'name': p.name,
        'title': p.title,
        'bio': p.bio,
        'city': p.city,
        // A hidden number is not stored in the public document at all.
        'phone': p.showPhone ? p.phone : '',
        'showPhone': p.showPhone,
        'education': p.education,
        'certificates': p.certificates,
        'specialties': p.specialties,
        'languages': p.languages,
        'experienceYears': p.experienceYears,
        'accepting': p.accepting,
      });

  @override
  Future<void> uploadPhoto(String id, Uint8List bytes) async {
    final ref = _storage.ref('avatars/$id/photo.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    await _col.doc(id).update({'photoUrl': await ref.getDownloadURL()});
  }

  @override
  Future<void> uploadDocument(String id, Uint8List bytes) async {
    final path = 'documents/$id/diploma.jpg';
    await _storage
        .ref(path)
        .putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    final current = (await _col.doc(id).get()).data();
    await _col.doc(id).update({
      'documentPath': path,
      // A rejected applicant who uploads again goes back into the queue.
      if (current?['verification'] == 'rejected') 'verification': 'pending',
    });
  }
}

class FirestoreHealthRepository implements HealthRepository {
  FirestoreHealthRepository(this._db);
  final FirebaseFirestore _db;

  DocumentReference<Json> _doc(String id) => _db.collection('clients').doc(id);

  @override
  Stream<HealthProfile> watch(String clientId) =>
      _doc(clientId).snapshots().map((s) {
        final d = s.data() ?? const <String, dynamic>{};
        return HealthProfile(
          birthYear: d.integer('birthYear'),
          gender: d.str('gender'),
          heightCm: d.number('heightCm'),
          weightKg: d.number('weightKg'),
          targetKg: d.number('targetKg'),
          activity: d.str('activity'),
          goal: d.str('goal'),
          allergies: d.str('allergies'),
          conditions: d.str('conditions'),
          medications: d.str('medications'),
          dislikes: d.str('dislikes'),
          notes: d.str('notes'),
          consent: d.flag('consent'),
        );
      });

  @override
  Future<void> save(String clientId, HealthProfile p) => _doc(clientId).set({
        'birthYear': p.birthYear,
        'gender': p.gender,
        'heightCm': p.heightCm,
        'weightKg': p.weightKg,
        'targetKg': p.targetKg,
        'activity': p.activity,
        'goal': p.goal,
        'allergies': p.allergies,
        'conditions': p.conditions,
        'medications': p.medications,
        'dislikes': p.dislikes,
        'notes': p.notes,
        'consent': p.consent,
      }, SetOptions(merge: true));

  @override
  Stream<List<Measurement>> watchMeasurements(String clientId) => _doc(clientId)
      .collection('measurements')
      .orderBy('at', descending: true)
      .limit(60)
      .watchAs((_, d) => Measurement(
          at: d.date('at'),
          weightKg: d.number('weightKg') ?? 0,
          waistCm: d.number('waistCm')));

  @override
  Future<void> addMeasurement(String clientId, Measurement m) async {
    final batch = _db.batch()
      ..set(_doc(clientId).collection('measurements').doc(), {
        'at': Timestamp.fromDate(m.at),
        'weightKg': m.weightKg,
        'waistCm': m.waistCm,
      })
      ..set(_doc(clientId), {'weightKg': m.weightKg}, SetOptions(merge: true));
    await batch.commit();
  }
}
