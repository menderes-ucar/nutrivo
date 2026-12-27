import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../auth/domain/auth.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/firestore_plan_repository.dart';
import '../domain/plan.dart';

final planRepositoryProvider = Provider<PlanRepository>(
    (ref) => FirestorePlanRepository(ref.watch(firestoreProvider)));

final templatesProvider = StreamProvider.autoDispose<List<DietPlan>>((ref) => ref
    .watch(planRepositoryProvider)
    .watchTemplates(ref.watch(meProvider).id));

/// Plans of one client; a dietitian only sees the ones they wrote.
final clientPlansProvider =
    StreamProvider.autoDispose.family<List<DietPlan>, String>((ref, clientId) {
  final me = ref.watch(meProvider);
  return ref.watch(planRepositoryProvider).watchForClient(clientId,
      dietitianId: me.role == UserRole.dietitian ? me.id : null);
});
