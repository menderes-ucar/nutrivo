import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/firestore_moderation_repository.dart';
import '../domain/moderation.dart';

final moderationRepositoryProvider = Provider<ModerationRepository>(
    (ref) => FirestoreModerationRepository(ref.watch(firestoreProvider)));

final blockedProvider = StreamProvider.autoDispose<Set<String>>((ref) => ref
    .watch(moderationRepositoryProvider)
    .watchBlocked(ref.watch(meProvider).id));
final reviewsProvider = StreamProvider.autoDispose.family<List<Review>, String>(
    (ref, id) => ref.watch(moderationRepositoryProvider).watchReviews(id));
