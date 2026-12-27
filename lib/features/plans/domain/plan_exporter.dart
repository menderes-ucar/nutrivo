import 'dart:typed_data';

import '../../meals/domain/meal.dart';
import 'plan.dart';

/// Writing systems that need their own font in a generated document.
/// Latin, Cyrillic and Greek are covered by the base font.
enum PdfScript { arabic, georgian, chinese, japanese, korean }

Set<PdfScript> detectScripts(String text, String languageCode) {
  bool has(String range) => RegExp('[$range]').hasMatch(text);
  final kana = has(r'\u3040-\u30ff');
  final han = has(r'\u3400-\u9fff');
  return {
    if (has(r'\u0600-\u06ff\u0750-\u077f')) PdfScript.arabic,
    if (has(r'\u10a0-\u10ff\u1c90-\u1cbf')) PdfScript.georgian,
    if (has(r'\u1100-\u11ff\uac00-\ud7af')) PdfScript.korean,
    // Han characters are shared; the reader's language decides their shape.
    if (kana || (han && languageCode == 'ja')) PdfScript.japanese,
    if (han && !kana && languageCode != 'ja') PdfScript.chinese,
  };
}

/// Everything the document needs, already translated by the caller.
class PlanDocument {
  const PlanDocument({
    required this.plan,
    required this.languageCode,
    required this.dayLabels,
    required this.mealLabels,
    required this.notesLabel,
    required this.startLabel,
    this.preparedByLabel = '',
    this.dietitianName = '',
  });

  final DietPlan plan;
  final String languageCode, notesLabel, startLabel, preparedByLabel, dietitianName;
  final List<String> dayLabels;
  final Map<MealType, String> mealLabels;

  String get allText => [
        plan.title,
        plan.notes,
        notesLabel,
        startLabel,
        preparedByLabel,
        dietitianName,
        ...dayLabels,
        ...mealLabels.values,
        for (final day in plan.days) ...day.values,
      ].join(' ');
}

abstract interface class PlanExporter {
  Future<Uint8List> export(PlanDocument document);
}
