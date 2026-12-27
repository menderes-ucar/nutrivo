import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/dates.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/meal.dart';
import 'meal_providers.dart';

extension MealTypeLabel on MealType {
  String label(BuildContext c) => switch (this) {
        MealType.breakfast => c.l.breakfast,
        MealType.morningSnack => c.l.morningSnack,
        MealType.lunch => c.l.lunch,
        MealType.afternoonSnack => c.l.afternoonSnack,
        MealType.dinner => c.l.dinner,
        MealType.eveningSnack => c.l.eveningSnack,
      };
}

Future<Uint8List?> pickImage() async {
  final file = await ImagePicker()
      .pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
  return file?.readAsBytes();
}

/// Day-by-day food diary. The client edits it; the dietitian comments on it.
class MealsScreen extends ConsumerStatefulWidget {
  const MealsScreen({super.key, required this.clientId, this.embedded = false});
  final String clientId;
  final bool embedded;

  @override
  ConsumerState<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends ConsumerState<MealsScreen> {
  DateTime _day = dateOnly(DateTime.now());

  void _shift(int days) => setState(
      () => _day = DateTime(_day.year, _day.month, _day.day + days));

  @override
  Widget build(BuildContext context) {
    final mine = ref.watch(meProvider).id == widget.clientId;
    final meals = ref.watch(
        dayMealsProvider((clientId: widget.clientId, day: dayKey(_day))));
    final isToday = _day == dateOnly(DateTime.now());

    final body = Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left)),
        TextButton(
          onPressed: () async {
            final picked = await showDatePicker(
                context: context,
                initialDate: _day,
                firstDate: DateTime(2024),
                lastDate: DateTime.now());
            if (picked != null) setState(() => _day = picked);
          },
          child: Text(MaterialLocalizations.of(context).formatFullDate(_day)),
        ),
        IconButton(
            onPressed: isToday ? null : () => _shift(1),
            icon: const Icon(Icons.chevron_right)),
      ]),
      Expanded(
        child: AsyncView(
          meals,
          (list) => list.isEmpty
              ? const EmptyState(icon: Icons.restaurant)
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  children: [for (final m in list) _MealCard(m, mine: mine)]),
        ),
      ),
    ]);

    return Scaffold(
      appBar: widget.embedded ? null : AppBar(title: Text(context.l.meals)),
      body: body,
      floatingActionButton: mine
          ? FloatingActionButton.extended(
              heroTag: 'addMeal',
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(context.l.addMeal),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) =>
                    _AddMealSheet(clientId: widget.clientId, day: dayKey(_day)),
              ),
            )
          : null,
    );
  }
}

class _MealCard extends ConsumerWidget {
  const _MealCard(this.meal, {required this.mine});
  final Meal meal;
  final bool mine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(mealRepositoryProvider);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (meal.photoUrl.isNotEmpty)
          Image.network(meal.photoUrl, height: 180, fit: BoxFit.cover),
        ListTile(
          title: Text(meal.type.label(context),
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: meal.text.isEmpty ? null : Text(meal.text),
          trailing: mine
              ? IconButton(
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => guard(context, () => repo.delete(meal.id)))
              : IconButton(
                  icon: const Icon(Icons.rate_review_outlined),
                  tooltip: context.l.writeFeedback,
                  onPressed: () async {
                    final text = await askText(context, context.l.writeFeedback,
                        initial: meal.feedback);
                    if (text == null || !context.mounted) return;
                    await guard(context, () => repo.setFeedback(meal.id, text));
                  }),
        ),
        if (meal.feedback.isNotEmpty)
          Container(
            color: AppColors.lime.withValues(alpha: 0.25),
            padding: const EdgeInsets.all(14),
            child: Text('${context.l.feedback}: ${meal.feedback}'),
          ),
      ]),
    );
  }
}

class _AddMealSheet extends ConsumerStatefulWidget {
  const _AddMealSheet({required this.clientId, required this.day});
  final String clientId, day;

  @override
  ConsumerState<_AddMealSheet> createState() => _AddMealSheetState();
}

class _AddMealSheetState extends ConsumerState<_AddMealSheet> {
  MealType _type = MealType.breakfast;
  final _text = TextEditingController();
  Uint8List? _photo;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_text.text.trim().isEmpty && _photo == null) return;
    setState(() => _saving = true);
    final ok = await guard(
      context,
      () => ref.read(mealRepositoryProvider).add(
            Meal(
                clientId: widget.clientId,
                day: widget.day,
                type: _type,
                text: _text.text.trim()),
            photo: _photo,
          ),
    );
    if (!mounted) return;
    ok ? Navigator.pop(context) : setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 0, 16, MediaQuery.viewInsetsOf(context).bottom + 16),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Wrap(spacing: 8, children: [
              for (final t in MealType.values)
                ChoiceChip(
                    label: Text(t.label(context)),
                    selected: t == _type,
                    onSelected: (_) => setState(() => _type = t)),
            ]),
            const SizedBox(height: 12),
            TextField(
                controller: _text,
                maxLines: 3,
                maxLength: 1000,
                decoration: InputDecoration(hintText: context.l.mealHint)),
            if (_photo != null) Image.memory(_photo!, height: 140),
            TextButton.icon(
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(context.l.photo),
              onPressed: () async {
                final bytes = await pickImage();
                if (bytes != null && mounted) setState(() => _photo = bytes);
              },
            ),
            SizedBox(
                width: double.infinity,
                child: FilledButton(
                    onPressed: _saving ? null : _save, child: Text(context.l.save))),
          ]),
        ),
      );
}
