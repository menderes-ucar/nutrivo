import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class PushService {
  PushService(this._messaging, this._db);
  final FirebaseMessaging _messaging;
  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _db.collection('users').doc(uid).collection('private').doc('push');

  Future<void> register(String uid) async {
    try {
      await _messaging.requestPermission();
      await _messaging.setForegroundNotificationPresentationOptions(
          alert: true, badge: true, sound: true);
      final token = await _messaging.getToken();
      if (token != null) await save(uid, token);
    } catch (e) {
      debugPrint('Push unavailable: $e');
    }
  }

  Future<void> save(String uid, String token) => _doc(uid).set({
        'tokens': FieldValue.arrayUnion([token])
      }, SetOptions(merge: true));

  Future<void> unregister(String uid) async {
    try {
      final token = await _messaging.getToken();
      if (token == null) return;
      await _doc(uid).set({
        'tokens': FieldValue.arrayRemove([token])
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Push unregister failed: $e');
    }
  }

  Stream<String> get tokenRefresh => _messaging.onTokenRefresh;
}
