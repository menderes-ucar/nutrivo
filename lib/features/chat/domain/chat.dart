class ChatMessage {
  const ChatMessage(
      {required this.id, required this.senderId, required this.text, required this.sentAt});
  final String id, senderId, text;
  final DateTime sentAt;
}

abstract interface class ChatRepository {
  Stream<List<ChatMessage>> watch(String connectionId);
  Future<void> send(String connectionId, String senderId, String text);
  Future<void> markRead(String connectionId, {required bool asClient});
}
