import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore_x.dart';
import '../domain/chat.dart';

class FirestoreChatRepository implements ChatRepository {
  FirestoreChatRepository(this._db);
  final FirebaseFirestore _db;

  CollectionReference<Json> _messages(String id) =>
      _db.collection('connections').doc(id).collection('messages');

  @override
  Stream<List<ChatMessage>> watch(String connectionId) => _messages(connectionId)
      .orderBy('sentAt', descending: true)
      .limit(200)
      .watchAs((id, d) => ChatMessage(
            id: id,
            senderId: d.str('senderId'),
            text: d.str('text'),
            sentAt: d.date('sentAt'),
          ));

  /// Preview, unread counter and push are handled by a Cloud Function.
  @override
  Future<void> send(String connectionId, String senderId, String text) =>
      _messages(connectionId).add({
        'senderId': senderId,
        'text': text,
        'sentAt': FieldValue.serverTimestamp(),
      });

  @override
  Future<void> markRead(String connectionId, {required bool asClient}) => _db
      .collection('connections')
      .doc(connectionId)
      .update({asClient ? 'unreadClient' : 'unreadDietitian': 0});
}
