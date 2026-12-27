import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/providers.dart';
import '../../../core/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../moderation/presentation/moderation_actions.dart';
import '../data/firestore_admin_repository.dart';
import '../domain/admin.dart';

final adminRepositoryProvider = Provider<AdminRepository>((ref) =>
    FirestoreAdminRepository(ref.watch(firestoreProvider),
        ref.watch(storageProvider), ref.watch(functionsProvider)));
final _reports = StreamProvider.autoDispose(
    (ref) => ref.watch(adminRepositoryProvider).watchOpenReports());
final _pending = StreamProvider.autoDispose(
    (ref) => ref.watch(adminRepositoryProvider).watchPending());
final _users = StreamProvider.autoDispose(
    (ref) => ref.watch(adminRepositoryProvider).watchUsers());

class AdminShell extends ConsumerWidget {
  const AdminShell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(adminRepositoryProvider);
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.l.admin),
          actions: [
            IconButton(
                tooltip: context.l.logout,
                icon: const Icon(Icons.logout),
                onPressed: () => ref.read(authRepositoryProvider).signOut()),
          ],
          bottom: TabBar(tabs: [
            Tab(text: context.l.reports),
            Tab(text: context.l.verification),
            Tab(text: context.l.users),
          ]),
        ),
        body: TabBarView(children: [
          AsyncView(
            ref.watch(_reports),
            (list) => list.isEmpty
                ? const EmptyState(icon: Icons.flag_outlined)
                : ListView(padding: const EdgeInsets.all(12), children: [
                    for (final r in list)
                      Card(
                        child: Column(children: [
                          ListTile(
                            title: Text('${r.targetName} · ${r.reason.label(context)}'),
                            subtitle: Text([r.details, r.evidence]
                                .where((s) => s.isNotEmpty)
                                .join('\n— ')),
                          ),
                          OverflowBar(children: [
                            TextButton(
                                onPressed: () => guard(context,
                                    () => repo.setBanned(r.targetId, true),
                                    success: context.l.saved),
                                child: Text(context.l.ban)),
                            FilledButton(
                                onPressed: () => guard(
                                    context, () => repo.resolveReport(r.id)),
                                child: Text(context.l.resolve)),
                          ]),
                        ]),
                      ),
                  ]),
          ),
          AsyncView(
            ref.watch(_pending),
            (list) => list.isEmpty
                ? const EmptyState(icon: Icons.verified_outlined)
                : ListView(padding: const EdgeInsets.all(12), children: [
                    for (final d in list)
                      Card(
                        child: Column(children: [
                          ListTile(title: Text(d.name)),
                          OverflowBar(children: [
                            if (d.documentPath.isNotEmpty)
                              TextButton(
                                onPressed: () => guard(context, () async {
                                  final url =
                                      await repo.documentUrl(d.documentPath);
                                  await launchUrl(Uri.parse(url),
                                      mode: LaunchMode.externalApplication);
                                }),
                                child: Text(context.l.viewDocument),
                              ),
                            TextButton(
                                onPressed: () => guard(context,
                                    () => repo.setVerification(d.id, false)),
                                child: Text(context.l.reject)),
                            // No diploma, no approval.
                            FilledButton(
                                onPressed: d.documentPath.isEmpty
                                    ? null
                                    : () => guard(context,
                                        () => repo.setVerification(d.id, true)),
                                child: Text(context.l.approve)),
                          ]),
                        ]),
                      ),
                  ]),
          ),
          AsyncView(
            ref.watch(_users),
            (list) => ListView(children: [
              for (final u in list)
                ListTile(
                  leading: Avatar(u.name),
                  title: Text(u.name),
                  subtitle: Text('${u.email} · ${u.role}'),
                  trailing: TextButton(
                    onPressed: () => guard(
                        context, () => repo.setBanned(u.id, !u.banned),
                        success: context.l.saved),
                    child: Text(u.banned ? context.l.unban : context.l.ban),
                  ),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}
