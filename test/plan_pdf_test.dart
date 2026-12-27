import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivo/features/meals/domain/meal.dart';
import 'package:nutrivo/features/plans/data/pdf_plan_exporter.dart';
import 'package:nutrivo/features/plans/domain/plan.dart';
import 'package:nutrivo/features/plans/domain/plan_exporter.dart';
import 'package:pdf/widgets.dart' as pw;

void main() {
  test('only the fonts a text needs are requested', () {
    expect(detectScripts('Şeftali, овсянка, γιαούρτι', 'tr'), isEmpty);
    expect(detectScripts('فطور', 'ar'), {PdfScript.arabic});
    expect(detectScripts('შვრია', 'ka'), {PdfScript.georgian});
    expect(detectScripts('早餐', 'zh'), {PdfScript.chinese});
    expect(detectScripts('朝食', 'ja'), {PdfScript.japanese});
    expect(detectScripts('ご飯', 'en'), {PdfScript.japanese});
    expect(detectScripts('아침', 'ko'), {PdfScript.korean});
  });

  test('a very long plan flows over several pages', () async {
    // Built-in fonts keep the test offline; the content is plain ASCII.
    final exporter =
        PdfPlanExporter(loadTheme: (_) async => pw.ThemeData.withFont());
    final long = 'oatmeal with fruit\n' * 120;
    final bytes = await exporter.export(PlanDocument(
      plan: DietPlan(
        dietitianId: 'd',
        title: 'Plan',
        days: List.generate(7, (_) => {MealType.breakfast: long}),
      ),
      languageCode: 'en',
      dayLabels: List.generate(7, (i) => 'Day ${i + 1}'),
      mealLabels: {for (final t in MealType.values) t: t.name},
      notesLabel: 'Notes',
      startLabel: 'Date: today',
    ));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
