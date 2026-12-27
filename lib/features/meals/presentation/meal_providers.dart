import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/dates.dart';
import '../../../core/providers.dart';
import '../data/firestore_meal_repository.dart';
import '../domain/meal.dart';

final mealRepositoryProvider = Provider<MealRepository>((ref) =>
    FirestoreMealRepository(
        ref.watch(firestoreProvider), ref.watch(storageProvider)));

typedef ClientDay = ({String clientId, String day});

final dayMealsProvider = StreamProvider.autoDispose.family<List<Meal>, ClientDay>(
    (ref, k) => ref.watch(mealRepositoryProvider).watchDay(k.clientId, k.day));
final waterProvider = StreamProvider.autoDispose.family<int, ClientDay>(
    (ref, k) => ref.watch(mealRepositoryProvider).watchWater(k.clientId, k.day));
final streakProvider =
    StreamProvider.autoDispose.family<int, String>((ref, clientId) {
  final now = DateTime.now();
  return ref
      .watch(mealRepositoryProvider)
      .watchLoggedDays(clientId, dayKey(now.subtract(const Duration(days: 90))))
      .map((days) => streakLength(days, now, dayKey));
});
