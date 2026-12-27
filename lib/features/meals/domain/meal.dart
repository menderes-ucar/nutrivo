import 'dart:typed_data';

enum MealType { breakfast, morningSnack, lunch, afternoonSnack, dinner, eveningSnack }

class Meal {
  const Meal({
    this.id = '',
    required this.clientId,
    required this.day,
    required this.type,
    this.text = '',
    this.photoUrl = '',
    this.feedback = '',
  });
  final String id, clientId, day, text, photoUrl, feedback;
  final MealType type;
}

/// Consecutive days with at least one logged meal. An empty today does not
/// break the streak, because the day is not over yet.
int streakLength(Set<String> loggedDays, DateTime today,
    String Function(DateTime) key) {
  var cursor = DateTime(today.year, today.month, today.day);
  if (!loggedDays.contains(key(cursor))) {
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  var count = 0;
  while (loggedDays.contains(key(cursor))) {
    count++;
    cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
  }
  return count;
}

abstract interface class MealRepository {
  Stream<List<Meal>> watchDay(String clientId, String day);
  Stream<Set<String>> watchLoggedDays(String clientId, String sinceDay);
  Future<void> add(Meal meal, {Uint8List? photo});
  Future<void> delete(String id);
  Future<void> setFeedback(String id, String feedback);
  Stream<int> watchWater(String clientId, String day);
  Future<void> setWater(String clientId, String day, int glasses);
}
