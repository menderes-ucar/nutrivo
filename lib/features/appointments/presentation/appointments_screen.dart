import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/widgets.dart';
import '../../auth/domain/auth.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../connections/domain/connection.dart';
import '../domain/appointment.dart';
import 'appointment_providers.dart';

extension on AppointmentStatus {
  String label(BuildContext c) => switch (this) {
        AppointmentStatus.requested => c.l.statusRequested,
        AppointmentStatus.confirmed => c.l.statusConfirmed,
        AppointmentStatus.cancelled => c.l.statusCancelled,
        AppointmentStatus.completed => c.l.statusCompleted,
      };
}

String formatWhen(BuildContext context, DateTime d) {
  final m = MaterialLocalizations.of(context);
  return '${m.formatMediumDate(d)} · ${m.formatTimeOfDay(TimeOfDay.fromDateTime(d))}';
}

/// Date + time picker. Times are snapped to half-hour slots.
Future<void> bookAppointment(
    BuildContext context, WidgetRef ref, Connection connection) async {
  final now = DateTime.now();
  final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)));
  if (date == null || !context.mounted) return;
  final time = await showTimePicker(
      context: context, initialTime: const TimeOfDay(hour: 10, minute: 0));
  if (time == null || !context.mounted) return;
  final start = DateTime(date.year, date.month, date.day, time.hour,
      time.minute < 30 ? 0 : 30);
  if (!Appointment.isBookable(start, DateTime.now())) {
    return context.toast(context.l.slotTaken);
  }
  final online = await showDialog<bool>(
    context: context,
    builder: (d) => SimpleDialog(title: Text(formatWhen(context, start)), children: [
      SimpleDialogOption(
          onPressed: () => Navigator.pop(d, true), child: Text(context.l.online)),
      SimpleDialogOption(
          onPressed: () => Navigator.pop(d, false), child: Text(context.l.inPerson)),
    ]),
  );
  if (online == null || !context.mounted) return;
  final byDietitian = ref.read(meProvider).role == UserRole.dietitian;
  try {
    await ref.read(appointmentRepositoryProvider).book(Appointment(
          dietitianId: connection.dietitianId,
          clientId: connection.clientId,
          dietitianName: connection.dietitianName,
          clientName: connection.clientName,
          start: start,
          online: online,
          status: byDietitian
              ? AppointmentStatus.confirmed
              : AppointmentStatus.requested,
        ));
    if (context.mounted) context.toast(context.l.saved);
  } on SlotTakenException {
    if (context.mounted) context.toast(context.l.slotTaken);
  } catch (_) {
    if (context.mounted) context.toast(context.l.errorGeneric);
  }
}

class AppointmentTile extends ConsumerWidget {
  const AppointmentTile(this.a, {super.key});
  final Appointment a;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDietitian = ref.watch(meProvider).role == UserRole.dietitian;
    final repo = ref.read(appointmentRepositoryProvider);
    void set(AppointmentStatus s) => guard(context, () => repo.setStatus(a, s));
    final link = Uri.tryParse(a.link);
    final canJoin = link != null && link.scheme == 'https';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(children: [
          ListTile(
            leading: Icon(a.online ? Icons.videocam_outlined : Icons.place_outlined),
            title: Text(isDietitian ? a.clientName : a.dietitianName),
            subtitle: Text('${formatWhen(context, a.start)}\n'
                '${a.online ? context.l.online : context.l.inPerson} · ${a.status.label(context)}'),
            isThreeLine: true,
          ),
          if (a.isOpen)
            OverflowBar(alignment: MainAxisAlignment.end, children: [
              if (canJoin)
                TextButton(
                    onPressed: () =>
                        launchUrl(link, mode: LaunchMode.externalApplication),
                    child: Text(context.l.meetingLink)),
              if (isDietitian && a.online)
                IconButton(
                  icon: const Icon(Icons.add_link),
                  tooltip: context.l.meetingLink,
                  onPressed: () async {
                    final url = await askText(context, context.l.meetingLink,
                        initial: a.link, lines: 1);
                    if (url == null || !context.mounted) return;
                    await guard(context,
                        () => repo.setStatus(a, a.status, link: url));
                  },
                ),
              TextButton(
                  onPressed: () => set(AppointmentStatus.cancelled),
                  child: Text(context.l.cancel)),
              if (isDietitian && a.status == AppointmentStatus.requested)
                FilledButton(
                    onPressed: () => set(AppointmentStatus.confirmed),
                    child: Text(context.l.accept)),
              if (isDietitian &&
                  a.status == AppointmentStatus.confirmed &&
                  a.start.isBefore(DateTime.now()))
                FilledButton(
                    onPressed: () => set(AppointmentStatus.completed),
                    child: Text(context.l.statusCompleted)),
            ]),
        ]),
      ),
    );
  }
}

class AppointmentsScreen extends ConsumerWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: Text(context.l.calendar)),
        body: AsyncView(
          ref.watch(appointmentsProvider),
          (list) => list.isEmpty
              ? const EmptyState(icon: Icons.event_outlined)
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final a in list.reversed) AppointmentTile(a)
                ]),
        ),
      );
}

class NextAppointmentCard extends ConsumerWidget {
  const NextAppointmentCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = (ref.watch(appointmentsProvider).valueOrNull ?? [])
        .where((a) => a.isOpen && a.start.isAfter(DateTime.now()))
        .firstOrNull;
    return next == null
        ? const EmptyState(icon: Icons.event_outlined)
        : AppointmentTile(next);
  }
}
