import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../../../core/widgets.dart';
import '../../meals/domain/meal.dart';
import '../../meals/presentation/meals_screen.dart';
import '../../profile/presentation/profile_providers.dart';
import '../data/pdf_plan_exporter.dart';
import '../domain/plan.dart';
import '../domain/plan_exporter.dart';

final planExporterProvider =
    Provider<PlanExporter>((_) => const PdfPlanExporter());

/// Builds the PDF and opens the system share sheet (save, mail, message, print).
class PlanPdfButton extends ConsumerStatefulWidget {
  const PlanPdfButton({super.key, required this.plan});

  /// Read at tap time so unsaved edits are included.
  final DietPlan Function() plan;

  @override
  ConsumerState<PlanPdfButton> createState() => _PlanPdfButtonState();
}

class _PlanPdfButtonState extends ConsumerState<PlanPdfButton> {
  bool _busy = false;

  Future<void> _export() async {
    final plan = widget.plan();
    final l = context.l;
    final language = Localizations.localeOf(context).languageCode;
    final date =
        MaterialLocalizations.of(context).formatMediumDate(plan.startDate);
    final mealLabels = {
      for (final type in MealType.values) type: type.label(context)
    };
    // iPad anchors the share sheet to the tapped button.
    final box = context.findRenderObject() as RenderBox?;
    final bounds =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;

    setState(() => _busy = true);
    await guard(context, () async {
      var dietitian = '';
      try {
        final profile = await ref
            .read(dietitianRepositoryProvider)
            .watch(plan.dietitianId)
            .first;
        dietitian = profile?.name ?? '';
      } catch (e) {
        // A former client may no longer see the profile; export without it.
        debugPrint('$e');
      }
      final bytes = await ref.read(planExporterProvider).export(PlanDocument(
            plan: plan,
            languageCode: language,
            dayLabels: [
              for (var i = 0; i < plan.days.length; i++) l.day(i + 1)
            ],
            mealLabels: mealLabels,
            notesLabel: l.notes,
            startLabel: '${l.date}: $date',
            preparedByLabel: l.preparedBy,
            dietitianName: dietitian,
          ));
      final name = plan.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();
      await Printing.sharePdf(
          bytes: bytes,
          filename: '${name.isEmpty ? 'plan' : name}.pdf',
          bounds: bounds);
    });
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: context.l.exportPdf,
        onPressed: _busy ? null : _export,
        icon: _busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.picture_as_pdf_outlined),
      );
}
