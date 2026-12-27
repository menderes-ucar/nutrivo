import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/firestore_connection_repository.dart';
import '../domain/connection.dart';

final connectionRepositoryProvider = Provider<ConnectionRepository>(
    (ref) => FirestoreConnectionRepository(ref.watch(firestoreProvider)));

final connectionsProvider = StreamProvider.autoDispose<List<Connection>>((ref) {
  final me = ref.watch(meProvider);
  return ref.watch(connectionRepositoryProvider).watchFor(me.id, me.role);
});
