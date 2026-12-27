import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../auth/domain/auth.dart';
import '../../chat/presentation/chat_screens.dart';
import '../../meals/presentation/meals_screen.dart';
import '../../moderation/presentation/moderation_actions.dart';
import '../../plans/domain/plan.dart';
import '../../plans/presentation/plan_providers.dart';
import '../../plans/presentation/plans_screens.dart';
import '../../profile/presentation/health_view.dart';
import '../domain/connection.dart';
import 'connection_providers.dart';

/// Dietitian's home: incoming requests first, then the client list.
class ClientsScreen extends ConsumerWidget {
  const ClientsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(connectionRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l.clients)),
      body: AsyncView(ref.watch(connectionsProvider), (all) {
        final pending =
            all.where((c) => c.status == ConnectionStatus.pending).toList();
        final active = all.where((c) => c.isActive).toList()
          ..sort((a, b) => a.clientName.compareTo(b.clientName));
        if (pending.isEmpty && active.isEmpty) {
          return const EmptyState(icon: Icons.groups_outlined);
        }
        return ListView(padding: const EdgeInsets.all(16), children: [
          if (pending.isNotEmpty) SectionTitle(context.l.requests),
          for (final c in pending)
            Card(
              child: ListTile(
                leading: Avatar(c.clientName),
                title: Text(c.clientName),
                subtitle: Text(c.intro),
                trailing: Wrap(children: [
                  IconButton(
                      tooltip: context.l.reject,
                      icon: const Icon(Icons.close),
                      onPressed: () => guard(context, () => repo.remove(c.id))),
                  IconButton.filled(
                      tooltip: context.l.accept,
                      icon: const Icon(Icons.check),
                      onPressed: () => guard(context,
                          () => repo.setStatus(c.id, ConnectionStatus.active))),
                ]),
              ),
            ),
          if (active.isNotEmpty) SectionTitle(context.l.connected),
          for (final c in active)
            Card(
              child: ListTile(
                leading: Avatar(c.clientName),
                title: Text(c.clientName),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push(ClientDetailScreen(connection: c)),
              ),
            ),
        ]);
      }),
    );
  }
}

class ClientDetailScreen extends ConsumerWidget {
  const ClientDetailScreen({super.key, required this.connection});
  final Connection connection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = connection;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(c.clientName),
          actions: [
            IconButton(
                tooltip: context.l.chats,
                icon: const Icon(Icons.chat_bubble_outline),
                onPressed: () => context.push(ChatScreen(connection: c))),
            IconButton(
                tooltip: context.l.bookAppointment,
                icon: const Icon(Icons.event_available),
                onPressed: () => bookAppointment(context, ref, c)),
            IconButton(
                tooltip: context.l.endConnection,
                icon: const Icon(Icons.link_off),
                onPressed: () async {
                  final ok = await guard(
                      context,
                      () => ref
                          .read(connectionRepositoryProvider)
                          .setStatus(c.id, ConnectionStatus.ended));
                  if (ok && context.mounted) Navigator.pop(context);
                }),
            SafetyMenu(
                targetId: c.otherId(UserRole.dietitian),
                targetName: c.clientName),
          ],
          bottom: TabBar(tabs: [
            Tab(text: context.l.meals),
            Tab(text: context.l.healthInfo),
            Tab(text: context.l.plans),
          ]),
        ),
        body: TabBarView(children: [
          MealsScreen(clientId: c.clientId, embedded: true),
          HealthView(clientId: c.clientId),
          _ClientPlans(clientId: c.clientId, dietitianId: c.dietitianId),
        ]),
      ),
    );
  }
}

class _ClientPlans extends ConsumerWidget {
  const _ClientPlans({required this.clientId, required this.dietitianId});
  final String clientId, dietitianId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          heroTag: 'clientPlan',
          icon: const Icon(Icons.add),
          label: Text(context.l.newPlan),
          onPressed: () => context.push(PlanEditorScreen(
              plan: DietPlan(dietitianId: dietitianId, clientId: clientId))),
        ),
        body: AsyncView(
          ref.watch(clientPlansProvider(clientId)),
          (plans) => plans.isEmpty
              ? const EmptyState(icon: Icons.assignment_outlined)
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final p in plans)
                    Card(
                      child: ListTile(
                        title: Text(p.title),
                        subtitle: Text(MaterialLocalizations.of(context)
                            .formatMediumDate(p.startDate)),
                        onTap: () => context.push(PlanEditorScreen(plan: p)),
                        trailing: IconButton(
                            icon: const Icon(Icons.delete_outline),
                            onPressed: () => guard(context,
                                () => ref.read(planRepositoryProvider).delete(p.id))),
                      ),
                    ),
                ]),
        ),
      );
}
