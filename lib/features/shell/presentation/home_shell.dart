import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../auth/domain/auth.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../chat/presentation/chat_screens.dart';
import '../../connections/presentation/clients_screen.dart';
import '../../connections/presentation/connection_providers.dart';
import '../../meals/presentation/meals_screen.dart';
import '../../notifications/domain/notification_target.dart';
import '../../notifications/presentation/push_scope.dart';
import '../../plans/presentation/plans_screens.dart';
import '../../profile/presentation/client_profile_screen.dart';
import '../../profile/presentation/dietitian_profile_screen.dart';
import '../../profile/presentation/discover_screen.dart';
import 'client_home.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  Future<void> _open(Map<String, dynamic> data) async {
    ref.read(tappedNotificationProvider.notifier).state = null;
    final role = ref.read(meProvider).role;
    final target = NotificationTarget.resolve(data, role);
    // Close whatever is open so the destination is not buried.
    Navigator.of(context).popUntil((route) => route.isFirst);
    switch (target.kind) {
      case TargetKind.tab:
        setState(() => _index = target.tab);
      case TargetKind.appointments:
        context.push(const AppointmentsScreen());
      case TargetKind.chat || TargetKind.clientDetail:
        final me = ref.read(meProvider);
        // On a cold start the list may not have arrived yet.
        final all = await ref
            .read(connectionRepositoryProvider)
            .watchFor(me.id, me.role)
            .first;
        final connection =
            all.where((c) => c.id == target.connectionId && c.isActive).firstOrNull;
        if (connection == null || !mounted) return;
        context.push(target.kind == TargetKind.chat
            ? ChatScreen(connection: connection)
            : ClientDetailScreen(connection: connection));
    }
  }

  @override
  void initState() {
    super.initState();
    // A tap may have been recorded before this shell started listening.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final data = ref.read(tappedNotificationProvider);
      if (mounted && data != null) _open(data);
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tappedNotificationProvider, (_, data) {
      if (data != null) _open(data);
    });
    final me = ref.watch(meProvider);
    final unread = (ref.watch(connectionsProvider).valueOrNull ?? [])
        .fold(0, (sum, c) => sum + c.unread(me.role));
    Widget chatIcon() => Badge(
        isLabelVisible: unread > 0,
        label: Text('$unread'),
        child: const Icon(Icons.chat_bubble_outline));

    final tabs = me.role == UserRole.client
        ? <(Widget, Widget, String)>[
            (const ClientHome(), const Icon(Icons.home_outlined), context.l.home),
            (MealsScreen(clientId: me.id), const Icon(Icons.restaurant), context.l.meals),
            (const DiscoverScreen(), const Icon(Icons.search), context.l.discover),
            (const ChatListScreen(), chatIcon(), context.l.chats),
            (const ClientProfileScreen(), const Icon(Icons.person_outline), context.l.profile),
          ]
        : <(Widget, Widget, String)>[
            (const ClientsScreen(), const Icon(Icons.groups_outlined), context.l.clients),
            (const PlanTemplatesScreen(), const Icon(Icons.assignment_outlined), context.l.plans),
            (const AppointmentsScreen(), const Icon(Icons.event_outlined), context.l.calendar),
            (const ChatListScreen(), chatIcon(), context.l.chats),
            (const DietitianProfileScreen(), const Icon(Icons.badge_outlined), context.l.profile),
          ];

    return Scaffold(
      body: IndexedStack(index: _index, children: [for (final t in tabs) t.$1]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (final t in tabs) NavigationDestination(icon: t.$2, label: t.$3)
        ],
      ),
    );
  }
}
