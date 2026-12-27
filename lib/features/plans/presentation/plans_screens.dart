import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../connections/presentation/connection_providers.dart';
import '../../meals/domain/meal.dart';
import '../../meals/presentation/meals_screen.dart';
import '../domain/plan.dart';
import 'plan_pdf_button.dart';
import 'plan_providers.dart';

class DayPlanCard extends StatelessWidget {
  const DayPlanCard(
      {super.key, required this.title, required this.day, this.action});
  final Widget? action;
  final String title;
  final DayPlan day;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                  child: Text(title, style: context.theme.textTheme.titleMedium)),
              if (action != null) action!,
            ]),
            for (final type in MealType.values)
              if ((day[type] ?? '').isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text.rich(TextSpan(children: [
                    TextSpan(
                        text: '${type.label(context)}\n',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    TextSpan(text: day[type]),
                  ])),
                ),
          ]),
        ),
      );
}

class PlanTemplatesScreen extends ConsumerWidget {
  const PlanTemplatesScreen({super.key});

  Future<void> _assign(BuildContext context, WidgetRef ref, DietPlan plan) async {
    final clients = (ref.read(connectionsProvider).valueOrNull ?? [])
        .where((c) => c.isActive)
        .toList();
    final clientId = await showDialog<String>(
      context: context,
      builder: (d) => SimpleDialog(title: Text(context.l.assign), children: [
        if (clients.isEmpty) const EmptyState(),
        for (final c in clients)
          SimpleDialogOption(
              onPressed: () => Navigator.pop(d, c.clientId),
              child: Text(c.clientName)),
      ]),
    );
    if (clientId == null || !context.mounted) return;
    await guard(
        context,
        () => ref
            .read(planRepositoryProvider)
            .save(plan.assignTo(clientId, DateTime.now())),
        success: context.l.saved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l.plans)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'newPlan',
        icon: const Icon(Icons.add),
        label: Text(context.l.newPlan),
        onPressed: () =>
            context.push(PlanEditorScreen(plan: DietPlan(dietitianId: me.id))),
      ),
      body: AsyncView(
        ref.watch(templatesProvider),
        (plans) => plans.isEmpty
            ? const EmptyState(icon: Icons.assignment_outlined)
            : ListView(padding: const EdgeInsets.all(16), children: [
                for (final p in plans)
                  Card(
                    child: ListTile(
                      title: Text(p.title),
                      subtitle: Text(context.l.template),
                      onTap: () => context.push(PlanEditorScreen(plan: p)),
                      trailing: Wrap(children: [
                        IconButton(
                            tooltip: context.l.assign,
                            icon: const Icon(Icons.person_add_alt),
                            onPressed: () => _assign(context, ref, p)),
                        IconButton(
                            tooltip: context.l.delete,
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => guard(context,
                                () => ref.read(planRepositoryProvider).delete(p.id))),
                      ]),
                    ),
                  ),
              ]),
      ),
    );
  }
}

class PlanEditorScreen extends ConsumerStatefulWidget {
  const PlanEditorScreen({super.key, required this.plan});
  final DietPlan plan;

  @override
  ConsumerState<PlanEditorScreen> createState() => _PlanEditorScreenState();
}

class _PlanEditorScreenState extends ConsumerState<PlanEditorScreen> {
  late final DietPlan _draft = widget.plan.copyWith();
  late String _title = _draft.title;
  late String _notes = _draft.notes;
  int _day = 0;

  Future<void> _save() async {
    if (_title.trim().isEmpty) return context.toast(context.l.required);
    final ok = await guard(
        context,
        () => ref
            .read(planRepositoryProvider)
            .save(_draft.copyWith(title: _title.trim(), notes: _notes.trim())),
        success: context.l.saved);
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(_draft.isTemplate ? context.l.template : context.l.activePlan),
          actions: [
            PlanPdfButton(
                plan: () => _draft.copyWith(
                    title: _title.trim(), notes: _notes.trim())),
            TextButton(onPressed: _save, child: Text(context.l.save)),
          ],
        ),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(
              initialValue: _title,
              onChanged: (v) => _title = v,
              decoration: InputDecoration(labelText: context.l.planTitle)),
          const SizedBox(height: 8),
          TextFormField(
              initialValue: _notes,
              onChanged: (v) => _notes = v,
              maxLines: 3,
              decoration: InputDecoration(labelText: context.l.notes)),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [
            for (var i = 0; i < _draft.days.length; i++)
              ChoiceChip(
                  label: Text(context.l.day(i + 1)),
                  selected: i == _day,
                  onSelected: (_) => setState(() => _day = i)),
          ]),
          for (final type in MealType.values)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: TextFormField(
                key: ValueKey('$_day-${type.name}'),
                initialValue: _draft.days[_day][type],
                onChanged: (v) => _draft.days[_day][type] = v,
                minLines: 1,
                maxLines: 5,
                decoration: InputDecoration(labelText: type.label(context)),
              ),
            ),
        ]),
      );
}
