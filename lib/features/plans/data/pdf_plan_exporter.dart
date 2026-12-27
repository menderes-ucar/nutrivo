import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../meals/domain/meal.dart';
import '../domain/plan_exporter.dart';

typedef PdfThemeLoader = Future<pw.ThemeData> Function(Set<PdfScript> scripts);

/// Downloads (and caches) only the fonts the document actually needs.
/// The first export of a script therefore requires a connection.
Future<pw.ThemeData> loadGoogleFontTheme(Set<PdfScript> scripts) async {
  final fallback = <pw.Font>[];
  for (final script in scripts) {
    fallback.add(await switch (script) {
      // Amiri carries the Arabic presentation forms the pdf shaper relies on.
      PdfScript.arabic => PdfGoogleFonts.amiriRegular(),
      PdfScript.georgian => PdfGoogleFonts.notoSansGeorgianRegular(),
      PdfScript.chinese => PdfGoogleFonts.notoSansSCRegular(),
      PdfScript.japanese => PdfGoogleFonts.notoSansJPRegular(),
      PdfScript.korean => PdfGoogleFonts.notoSansKRRegular(),
    });
  }
  return pw.ThemeData.withFont(
    base: await PdfGoogleFonts.notoSansRegular(),
    bold: await PdfGoogleFonts.notoSansBold(),
    fontFallback: fallback,
  );
}

class PdfPlanExporter implements PlanExporter {
  const PdfPlanExporter({this.loadTheme = loadGoogleFontTheme});
  final PdfThemeLoader loadTheme;

  static const _emerald = PdfColor.fromInt(0xFF0E7C61);
  static const _deep = PdfColor.fromInt(0xFF073B33);

  @override
  Future<Uint8List> export(PlanDocument d) async {
    final theme =
        await loadTheme(detectScripts(d.allText, d.languageCode));
    final rtl = d.languageCode == 'ar';

    // Direction is decided per string, so Arabic meals inside a Latin-language
    // plan (and the reverse) still read correctly.
    pw.Widget text(String value, {double size = 11, PdfColor? color, bool bold = false}) =>
        pw.Text(
          value,
          textDirection: rtl || RegExp(r'[\u0600-\u06ff]').hasMatch(value)
              ? pw.TextDirection.rtl
              : pw.TextDirection.ltr,
          overflow: pw.TextOverflow.span,
          style: pw.TextStyle(
              fontSize: size,
              color: color,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal),
        );

    final document = pw.Document();
    document.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      theme: theme,
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      footer: (context) => pw.Center(
          child: pw.Text('Nutrivo - ${context.pageNumber}/${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600))),
      // A flat list lets long content flow across pages.
      build: (_) => [
        text(d.plan.title, size: 22, bold: true, color: _deep),
        if (d.dietitianName.isNotEmpty)
          text('${d.preparedByLabel}: ${d.dietitianName}', color: _emerald),
        text(d.startLabel, color: PdfColors.grey700),
        if (d.plan.notes.isNotEmpty) ...[
          pw.SizedBox(height: 10),
          text(d.notesLabel, bold: true),
          text(d.plan.notes),
        ],
        for (var i = 0; i < d.plan.days.length; i++)
          if (d.plan.days[i].values.any((v) => v.trim().isNotEmpty)) ...[
            pw.SizedBox(height: 14),
            text(d.dayLabels[i], size: 14, bold: true, color: _emerald),
            pw.Divider(color: _emerald, thickness: 0.7),
            for (final type in MealType.values)
              if ((d.plan.days[i][type] ?? '').trim().isNotEmpty) ...[
                pw.SizedBox(height: 4),
                text(d.mealLabels[type]!, bold: true),
                text(d.plan.days[i][type]!.trim()),
              ],
          ],
      ],
    ));
    return document.save();
  }
}
