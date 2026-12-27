import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../notifications/presentation/push_scope.dart';
import 'settings_providers.dart';

class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key, this.color});
  final Color? color;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: color),
        icon: const Icon(Icons.language),
        label: Text(languageNames[Localizations.localeOf(context).languageCode] ??
            'English'),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          showDragHandle: true,
          builder: (sheet) => SizedBox(
            height: MediaQuery.sizeOf(sheet).height * 0.7,
            child: ListView(children: [
              ListTile(
                title: Text(context.l.systemLanguage),
                onTap: () {
                  ref.read(localeProvider.notifier).set(null);
                  Navigator.pop(sheet);
                },
              ),
              for (final e in languageNames.entries)
                ListTile(
                  title: Text(e.value),
                  onTap: () {
                    ref.read(localeProvider.notifier).set(e.key);
                    Navigator.pop(sheet);
                  },
                ),
            ]),
          ),
        ),
      );
}

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(meProvider);
    final auth = ref.read(authRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(context.l.settings)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        ListTile(title: Text(context.l.language), trailing: const LanguageButton()),
        SectionTitle(context.l.notifications),
        SwitchListTile(
          title: Text(context.l.motivation),
          value: me.motivation,
          onChanged: (v) => guard(
              context, () => auth.updatePreferences(me.id, {'motivation': v})),
        ),
        SwitchListTile(
          title: Text(context.l.reminders),
          value: me.reminders,
          onChanged: (v) => guard(
              context, () => auth.updatePreferences(me.id, {'reminders': v})),
        ),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout),
          title: Text(context.l.logout),
          onTap: () async {
            await ref.read(pushServiceProvider).unregister(me.id);
            await auth.signOut();
          },
        ),
        ListTile(
          leading: const Icon(Icons.delete_forever),
          textColor: context.theme.colorScheme.error,
          title: Text(context.l.deleteAccount),
          onTap: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (d) => AlertDialog(
                content: Text(context.l.deleteConfirm),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(d, false),
                      child: Text(context.l.cancel)),
                  FilledButton(
                      onPressed: () => Navigator.pop(d, true),
                      child: Text(context.l.delete)),
                ],
              ),
            );
            if (ok == true && context.mounted) {
              await guard(context, auth.deleteAccount);
            }
          },
        ),
      ]),
    );
  }
}
