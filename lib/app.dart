import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'core/widgets.dart';
import 'features/admin/presentation/admin_shell.dart';
import 'features/auth/presentation/auth_providers.dart';
import 'features/auth/presentation/auth_screens.dart';
import 'features/notifications/presentation/push_scope.dart';
import 'features/settings/presentation/settings_providers.dart';
import 'features/shell/presentation/home_shell.dart';
import 'l10n/gen/app_localizations.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

class NutrivoApp extends ConsumerWidget {
  const NutrivoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(authBusyProvider);
    final session = busy ? null : ref.watch(sessionProvider).valueOrNull;
    return MaterialApp(
      // A new navigator per user, so no pushed screen survives sign-out.
      key: ValueKey(session?.uid ?? 'guest'),
      title: 'Nutrivo',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      locale: ref.watch(localeProvider),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const _Gate(),
    );
  }
}

class _Gate extends ConsumerWidget {
  const _Gate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authBusyProvider)) return const RoleScreen();
    return AsyncView(ref.watch(sessionProvider), (session) {
      if (session == null) return const RoleScreen();
      if (session.isAdmin) return const AdminShell();
      return AsyncView(ref.watch(accountProvider), (account) {
        if (account == null) return const ProvisioningScreen();
        if (account.banned) return const BannedScreen();
        return const PushScope(child: HomeShell());
      });
    });
  }
}
