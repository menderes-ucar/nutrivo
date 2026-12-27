import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../domain/profile.dart';
import 'profile_providers.dart';

String genderLabel(BuildContext c, String g) => switch (g) {
      'female' => c.l.female,
      'male' => c.l.male,
      'other' => c.l.other,
      _ => '',
    };

/// Read-only health card and weight history, shared by both roles.
class HealthView extends ConsumerWidget {
  const HealthView({super.key, required this.clientId});
  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      AsyncView(ref.watch(healthProvider(clientId)), (h) {
        final rows = <(String, String)>[
          (context.l.birthYear, h.birthYear == 0 ? '' : '${h.birthYear}'),
          (context.l.gender, genderLabel(context, h.gender)),
          (context.l.height, h.heightCm?.toStringAsFixed(0) ?? ''),
          (context.l.weight, h.weightKg?.toStringAsFixed(1) ?? ''),
          (context.l.targetWeight, h.targetKg?.toStringAsFixed(1) ?? ''),
          (context.l.bmi, h.bmi?.toStringAsFixed(1) ?? ''),
          (context.l.activity, h.activity),
          (context.l.goal, h.goal),
          (context.l.allergies, h.allergies),
          (context.l.conditions, h.conditions),
          (context.l.medications, h.medications),
          (context.l.dislikes, h.dislikes),
          (context.l.notes, h.notes),
        ];
        return ListView(padding: const EdgeInsets.all(16), children: [
          Card(
            child: Column(children: [
              for (final r in rows)
                if (r.$2.isNotEmpty)
                  ListTile(dense: true, title: Text(r.$1), subtitle: Text(r.$2)),
            ]),
          ),
          SectionTitle(context.l.progress),
          ProgressSection(clientId: clientId),
        ]);
      });
}

class ProgressSection extends ConsumerWidget {
  const ProgressSection({super.key, required this.clientId});
  final String clientId;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      AsyncView(ref.watch(measurementsProvider(clientId)), (list) {
        if (list.isEmpty) return const EmptyState(icon: Icons.show_chart);
        final m = MaterialLocalizations.of(context);
        return Column(children: [
          if (list.length > 1)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  height: 140,
                  width: double.infinity,
                  child: CustomPaint(painter: _LinePainter(list.reversed.toList())),
                ),
              ),
            ),
          for (final x in list.take(10))
            ListTile(
              dense: true,
              title: Text('${x.weightKg.toStringAsFixed(1)} kg'
                  '${x.waistCm == null ? '' : ' · ${x.waistCm!.toStringAsFixed(0)} cm'}'),
              trailing: Text(m.formatMediumDate(x.at)),
            ),
        ]);
      });
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.points);
  final List<Measurement> points;

  @override
  void paint(Canvas canvas, Size size) {
    final values = [for (final p in points) p.weightKg];
    final low = values.reduce((a, b) => a < b ? a : b);
    final high = values.reduce((a, b) => a > b ? a : b);
    final span = high - low == 0 ? 1.0 : high - low;
    Offset at(int i) => Offset(size.width * i / (values.length - 1),
        size.height - (values[i] - low) / span * (size.height - 8) - 4);
    final path = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < values.length; i++) {
      path.lineTo(at(i).dx, at(i).dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..color = AppColors.emerald
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round);
    for (var i = 0; i < values.length; i++) {
      canvas.drawCircle(at(i), 4, Paint()..color = AppColors.coral);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.points != points;
}
