import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/firestore_x.dart';
import '../domain/auth.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._db, this._functions);
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;
  final FirebaseFunctions _functions;

  DocumentReference<Json> _user(String uid) => _db.collection('users').doc(uid);

  @override
  Stream<Session?> watchSession() => _auth.idTokenChanges().asyncMap((u) async {
        if (u == null) return null;
        final token = await u.getIdTokenResult();
        return Session(uid: u.uid, isAdmin: token.claims?['admin'] == true);
      });

  @override
  Stream<Account?> watchAccount(String uid) => _user(uid).snapshots().map((s) {
        final d = s.data();
        if (d == null) return null;
        return Account(
          id: uid,
          role: UserRole.values.byName(d.str('role')),
          name: d.str('name'),
          email: d.str('email'),
          banned: d.flag('banned'),
          motivation: d.flag('motivation', true),
          reminders: d.flag('reminders', true),
        );
      });

  @override
  Future<void> signIn(String email, String password, UserRole role) async {
    final cred =
        await _auth.signInWithEmailAndPassword(email: email, password: password);
    final token = await cred.user!.getIdTokenResult();
    if (token.claims?['admin'] == true) return;
    final doc = await _user(cred.user!.uid).get();
    if (doc.data()?['role'] != role.name) {
      await _auth.signOut();
      throw WrongRoleException();
    }
  }

  @override
  Future<void> register(
      String name, String email, String password, UserRole role) async {
    final cred = await _auth.createUserWithEmailAndPassword(
        email: email, password: password);
    final uid = cred.user!.uid;
    final batch = _db.batch()
      ..set(_user(uid), {
        'role': role.name,
        'name': name,
        'email': email,
        'banned': false,
        'motivation': true,
        'reminders': true,
        'createdAt': FieldValue.serverTimestamp(),
      });
    if (role == UserRole.dietitian) {
      batch.set(_db.collection('dietitians').doc(uid), {
        'name': name,
        'verification': 'pending',
        'accepting': true,
        'ratingSum': 0,
        'ratingCount': 0,
        'inviteCode': _inviteCode(),
      });
    }
    await batch.commit();
  }

  /// Unambiguous alphabet (no 0/O, 1/I).
  String _inviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random.secure();
    return List.generate(8, (_) => chars[random.nextInt(chars.length)]).join();
  }

  @override
  Future<void> resetPassword(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  @override
  Future<void> updatePreferences(String uid, Map<String, Object> values) =>
      _user(uid).update(values);

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> deleteAccount() async {
    await _functions.httpsCallable('deleteMyAccount').call<void>();
    await _auth.signOut();
  }
}
