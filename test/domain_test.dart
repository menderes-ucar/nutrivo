import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivo/core/dates.dart';
import 'package:nutrivo/features/appointments/domain/appointment.dart';
import 'package:nutrivo/features/auth/domain/auth.dart';
import 'package:nutrivo/features/meals/domain/meal.dart';
import 'package:nutrivo/features/notifications/domain/notification_target.dart';
import 'package:nutrivo/features/plans/domain/plan.dart';
import 'package:nutrivo/features/profile/domain/profile.dart';

void main() {
  test('BMI needs both height and weight', () {
    expect(const HealthProfile(heightCm: 200, weightKg: 80).bmi, 20);
    expect(const HealthProfile(weightKg: 80).bmi, isNull);
  });

  test('streak survives an unlogged today', () {
    final today = DateTime(2026, 3, 1);
    expect(streakLength({'2026-02-28', '2026-02-27'}, today, dayKey), 2);
    expect(streakLength({'2026-02-27'}, today, dayKey), 0);
  });

  test('plan repeats from its start date', () {
    final plan = DietPlan(
      dietitianId: 'd',
      startDate: DateTime(2026, 1, 1),
      days: [
        {MealType.lunch: 'a'},
        {MealType.lunch: 'b'},
      ],
    );
    expect(plan.dayFor(DateTime(2026, 1, 4))[MealType.lunch], 'b');
    expect(plan.dayFor(DateTime(2025, 12, 31)), isEmpty);
  });

  test('assigning a template creates an independent copy', () {
    final template = DietPlan(id: 't', dietitianId: 'd');
    final copy = template.assignTo('c', DateTime(2026));
    copy.days[0][MealType.dinner] = 'soup';
    expect(copy.id, isEmpty);
    expect(template.days[0], isEmpty);
  });

  test('a tapped notification opens the matching place per role', () {
    NotificationTarget go(String type, UserRole role) =>
        NotificationTarget.resolve({'type': type, 'connectionId': 'd_c'}, role);
    expect(go('message', UserRole.client).kind, TargetKind.chat);
    expect(go('meal', UserRole.dietitian).kind, TargetKind.clientDetail);
    expect(go('apptConfirmed', UserRole.client).kind, TargetKind.appointments);
    expect(go('apptRequested', UserRole.dietitian).tab, 2);
    expect(go('feedback', UserRole.client).tab, 1);
    expect(go('request', UserRole.dietitian).tab, 0);
  });

  test('only future half-hour slots are bookable', () {
    final now = DateTime(2026, 1, 1, 9);
    expect(Appointment.isBookable(DateTime(2026, 1, 1, 9, 30), now), isTrue);
    expect(Appointment.isBookable(DateTime(2026, 1, 1, 9, 15), now), isFalse);
    expect(Appointment.isBookable(DateTime(2026, 1, 1, 8), now), isFalse);
  });
}
