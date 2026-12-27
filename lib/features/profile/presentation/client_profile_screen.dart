import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../settings/presentation/settings_screen.dart';
import '../domain/profile.dart';
import 'health_view.dart';
import 'profile_providers.dart';

double? parseNumber(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

class ClientProfileScreen extends ConsumerWidget {
  const ClientProfileScreen({super.key});

  Future<void> _measure(BuildContext context, WidgetRef ref, String id) async {
    final weight = parseNumber(await askText(context, context.l.weight, lines: 1) ?? '');
    if (weight == null || weight < 20 || weight > 400 || !context.mounted) return;
    final waist = parseNumber(await askText(context, context.l.waist, lines: 1) ?? '');
    if (!context.mounted) return;
    await guard(
        context,
        () => ref.read(healthRepositoryProvider).addMeasurement(
            id, Measurement(at: DateTime.now(), weightKg: weight, waistCm: waist)),
        success: context.l.saved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l.profile), actions: [
        IconButton(
            tooltip: context.l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(const SettingsScreen())),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        HeroHeader(title: me.name, subtitle: me.email),
        const SizedBox(height: 8),
        Card(
          child: Column(children: [
            ListTile(
                leading: const Icon(Icons.favorite_outline),
                title: Text(context.l.healthInfo),
                onTap: () => context.push(const HealthFormScreen())),
            ListTile(
                leading: const Icon(Icons.event_outlined),
                title: Text(context.l.calendar),
                onTap: () => context.push(const AppointmentsScreen())),
            ListTile(
                leading: const Icon(Icons.monitor_weight_outlined),
                title: Text(context.l.addMeasurement),
                onTap: () => _measure(context, ref, me.id)),
          ]),
        ),
        SectionTitle(context.l.progress),
        ProgressSection(clientId: me.id),
      ]),
    );
  }
}

class HealthFormScreen extends ConsumerWidget {
  const HealthFormScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(meProvider).id;
    return Scaffold(
      appBar: AppBar(title: Text(context.l.healthInfo)),
      body: AsyncView(
          ref.watch(healthProvider(id)), (h) => _HealthForm(id: id, initial: h)),
    );
  }
}

class _HealthForm extends ConsumerStatefulWidget {
  const _HealthForm({required this.id, required this.initial});
  final String id;
  final HealthProfile initial;

  @override
  ConsumerState<_HealthForm> createState() => _HealthFormState();
}

class _HealthFormState extends ConsumerState<_HealthForm> {
  late final HealthProfile h = widget.initial;
  late final _values = <String, String>{
    'birthYear': h.birthYear == 0 ? '' : '${h.birthYear}',
    'height': h.heightCm?.toString() ?? '',
    'weight': h.weightKg?.toString() ?? '',
    'target': h.targetKg?.toString() ?? '',
    'activity': h.activity,
    'goal': h.goal,
    'allergies': h.allergies,
    'conditions': h.conditions,
    'medications': h.medications,
    'dislikes': h.dislikes,
    'notes': h.notes,
  };
  late String _gender = h.gender;
  late bool _consent = h.consent;

  Widget _field(String key, String label, {bool number = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          initialValue: _values[key],
          onChanged: (v) => _values[key] = v,
          keyboardType: number
              ? const TextInputType.numberWithOptions(decimal: true)
              : TextInputType.multiline,
          maxLines: number ? 1 : null,
          decoration: InputDecoration(labelText: label),
        ),
      );

  Future<void> _save() async {
    String v(String k) => _values[k]!.trim();
    final ok = await guard(
      context,
      () => ref.read(healthRepositoryProvider).save(
            widget.id,
            HealthProfile(
              birthYear: int.tryParse(v('birthYear')) ?? 0,
              gender: _gender,
              heightCm: parseNumber(v('height')),
              weightKg: parseNumber(v('weight')),
              targetKg: parseNumber(v('target')),
              activity: v('activity'),
              goal: v('goal'),
              allergies: v('allergies'),
              conditions: v('conditions'),
              medications: v('medications'),
              dislikes: v('dislikes'),
              notes: v('notes'),
              consent: _consent,
            ),
          ),
      success: context.l.saved,
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) =>
      ListView(padding: const EdgeInsets.all(16), children: [
        _field('birthYear', context.l.birthYear, number: true),
        SegmentedButton<String>(
          emptySelectionAllowed: true,
          segments: [
            for (final g in const ['female', 'male', 'other'])
              ButtonSegment(value: g, label: Text(genderLabel(context, g))),
          ],
          selected: {if (_gender.isNotEmpty) _gender},
          onSelectionChanged: (s) => setState(() => _gender = s.firstOrNull ?? ''),
        ),
        const SizedBox(height: 12),
        _field('height', context.l.height, number: true),
        _field('weight', context.l.weight, number: true),
        _field('target', context.l.targetWeight, number: true),
        _field('activity', context.l.activity),
        _field('goal', context.l.goal),
        _field('allergies', context.l.allergies),
        _field('conditions', context.l.conditions),
        _field('medications', context.l.medications),
        _field('dislikes', context.l.dislikes),
        _field('notes', context.l.notes),
        CheckboxListTile(
            value: _consent,
            onChanged: (v) => setState(() => _consent = v ?? false),
            title: Text(context.l.consent)),
        FilledButton(onPressed: _save, child: Text(context.l.save)),
      ]);
}
