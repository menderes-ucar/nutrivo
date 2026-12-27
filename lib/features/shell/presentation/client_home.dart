import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/dates.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../meals/presentation/meal_providers.dart';
import '../../plans/presentation/plan_pdf_button.dart';
import '../../plans/presentation/plan_providers.dart';
import '../../plans/presentation/plans_screens.dart';

class ClientHome extends ConsumerWidget {
  const ClientHome({super.key});

  static const _waterGoal = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final today = DateTime.now();
    final key = (clientId: me.id, day: dayKey(today));
    final water = ref.watch(waterProvider(key)).valueOrNull ?? 0;
    final streak = ref.watch(streakProvider(me.id)).valueOrNull ?? 0;
    final plans = ref.watch(clientPlansProvider(me.id)).valueOrNull ?? [];
    void setWater(int n) => guard(context,
        () => ref.read(mealRepositoryProvider).setWater(me.id, key.day, n.clamp(0, 30)));

    return SafeArea(
      child: ListView(padding: const EdgeInsets.all(16), children: [
        HeroHeader(
          title: context.l.hello(me.name.split(' ').first),
          subtitle: context.l.appTagline,
          child: Chip(
            avatar: const Icon(Icons.local_fire_department, color: AppColors.coral),
            label: Text(context.l.streak(streak)),
          ),
        ),
        SectionTitle(context.l.water),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              SizedBox.square(
                dimension: 56,
                child: CircularProgressIndicator(
                  value: (water / _waterGoal).clamp(0, 1).toDouble(),
                  strokeWidth: 8,
                  color: AppColors.sky,
                  backgroundColor: AppColors.sky.withValues(alpha: 0.15),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(child: Text(context.l.glasses(water))),
              IconButton.outlined(
                  onPressed: () => setWater(water - 1), icon: const Icon(Icons.remove)),
              IconButton.filled(
                  onPressed: () => setWater(water + 1), icon: const Icon(Icons.add)),
            ]),
          ),
        ),
        SectionTitle(context.l.todayPlan),
        if (plans.isEmpty)
          const EmptyState(icon: Icons.assignment_outlined)
        else
          DayPlanCard(
            title: plans.first.title,
            day: plans.first.dayFor(today),
            action: PlanPdfButton(plan: () => plans.first),
          ),
        SectionTitle(context.l.nextAppointment),
        const NextAppointmentCard(),
      ]),
    );
  }
}
