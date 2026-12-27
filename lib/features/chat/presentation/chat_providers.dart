import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/firestore_chat_repository.dart';
import '../domain/chat.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
    (ref) => FirestoreChatRepository(ref.watch(firestoreProvider)));

final messagesProvider = StreamProvider.autoDispose
    .family<List<ChatMessage>, String>(
        (ref, id) => ref.watch(chatRepositoryProvider).watch(id));
