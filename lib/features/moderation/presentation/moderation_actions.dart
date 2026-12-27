import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/moderation.dart';
import 'moderation_providers.dart';

extension ReportReasonLabel on ReportReason {
  String label(BuildContext c) => switch (this) {
        ReportReason.spam => c.l.reasonSpam,
        ReportReason.abuse => c.l.reasonAbuse,
        ReportReason.fake => c.l.reasonFake,
        ReportReason.other => c.l.other,
      };
}

Future<void> reportUser(BuildContext context, WidgetRef ref,
    {required String targetId,
    required String targetName,
    String evidence = ''}) async {
  final reason = await showDialog<ReportReason>(
    context: context,
    builder: (d) => SimpleDialog(title: Text(context.l.reportReason), children: [
      for (final r in ReportReason.values)
        SimpleDialogOption(
            onPressed: () => Navigator.pop(d, r), child: Text(r.label(context))),
    ]),
  );
  if (reason == null || !context.mounted) return;
  final details = await askText(context, context.l.report);
  if (details == null || !context.mounted) return;
  await guard(
    context,
    () => ref.read(moderationRepositoryProvider).report(Report(
          reporterId: ref.read(meProvider).id,
          targetId: targetId,
          targetName: targetName,
          reason: reason,
          details: details,
          evidence: evidence,
        )),
    success: context.l.reportSent,
  );
}

class SafetyMenu extends ConsumerWidget {
  const SafetyMenu({super.key, required this.targetId, required this.targetName});
  final String targetId, targetName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final blocked =
        ref.watch(blockedProvider).valueOrNull?.contains(targetId) ?? false;
    return PopupMenuButton<bool>(
      onSelected: (isReport) {
        if (isReport) {
          reportUser(context, ref, targetId: targetId, targetName: targetName);
        } else {
          guard(
              context,
              () => ref
                  .read(moderationRepositoryProvider)
                  .setBlocked(ref.read(meProvider).id, targetId, !blocked));
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: true, child: Text(context.l.report)),
        PopupMenuItem(
            value: false,
            child: Text(blocked ? context.l.unblock : context.l.block)),
      ],
    );
  }
}
