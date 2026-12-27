import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore_x.dart';
import '../domain/moderation.dart';

class FirestoreModerationRepository implements ModerationRepository {
  FirestoreModerationRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Json> _blocked(String uid) =>
      _db.collection('users').doc(uid).collection('blocked');
  CollectionReference<Json> _reviews(String id) =>
      _db.collection('dietitians').doc(id).collection('reviews');

  @override
  Future<void> report(Report r) => _db.collection('reports').add({
        'reporterId': r.reporterId,
        'targetId': r.targetId,
        'targetName': r.targetName,
        'reason': r.reason.name,
        'details': r.details,
        'evidence': r.evidence,
        'status': 'open',
        'createdAt': FieldValue.serverTimestamp(),
      });

  @override
  Stream<Set<String>> watchBlocked(String uid) =>
      _blocked(uid).watchAs((id, _) => id).map((l) => l.toSet());

  @override
  Future<void> setBlocked(String uid, String otherId, bool blocked) => blocked
      ? _blocked(uid).doc(otherId).set({'at': FieldValue.serverTimestamp()})
      : _blocked(uid).doc(otherId).delete();

  @override
  Stream<List<Review>> watchReviews(String dietitianId) =>
      _reviews(dietitianId).limit(50).watchAs((id, d) => Review(
          clientId: id, stars: d.integer('stars'), comment: d.str('comment')));

  @override
  Future<void> review(String dietitianId, Review r) => _reviews(dietitianId)
      .doc(r.clientId)
      .set({'stars': r.stars, 'comment': r.comment});
}
