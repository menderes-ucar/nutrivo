import '../../meals/domain/meal.dart';

typedef DayPlan = Map<MealType, String>;

class DietPlan {
  DietPlan({
    this.id = '',
    required this.dietitianId,
    this.clientId = '',
    this.title = '',
    this.notes = '',
    DateTime? startDate,
    List<DayPlan>? days,
  })  : startDate = startDate ?? DateTime.now(),
        days = days ?? List.generate(7, (_) => <MealType, String>{});

  /// An empty [clientId] marks a reusable template.
  final String id, dietitianId, clientId, title, notes;
  final DateTime startDate;
  final List<DayPlan> days;

  bool get isTemplate => clientId.isEmpty;

  /// The plan repeats cyclically from its start date.
  DayPlan dayFor(DateTime date) {
    if (days.isEmpty) return const {};
    final start = DateTime.utc(startDate.year, startDate.month, startDate.day);
    final target = DateTime.utc(date.year, date.month, date.day);
    final diff = target.difference(start).inDays;
    return diff < 0 ? const {} : days[diff % days.length];
  }

  DietPlan copyWith({String? id, String? clientId, String? title, String? notes,
          DateTime? startDate, List<DayPlan>? days}) =>
      DietPlan(
        id: id ?? this.id,
        dietitianId: dietitianId,
        clientId: clientId ?? this.clientId,
        title: title ?? this.title,
        notes: notes ?? this.notes,
        startDate: startDate ?? this.startDate,
        days: days ?? [for (final d in this.days) {...d}],
      );

  /// A template stays untouched; the client receives an independent copy.
  DietPlan assignTo(String clientId, DateTime from) =>
      copyWith(id: '', clientId: clientId, startDate: from);
}

abstract interface class PlanRepository {
  Stream<List<DietPlan>> watchTemplates(String dietitianId);
  Stream<List<DietPlan>> watchForClient(String clientId, {String? dietitianId});
  Future<void> save(DietPlan plan);
  Future<void> delete(String id);
}
