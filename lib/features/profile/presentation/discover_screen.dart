import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../appointments/presentation/appointments_screen.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../chat/presentation/chat_screens.dart';
import '../../connections/domain/connection.dart';
import '../../connections/presentation/connection_providers.dart';
import '../../moderation/domain/moderation.dart';
import '../../moderation/presentation/moderation_actions.dart';
import '../../moderation/presentation/moderation_providers.dart';
import '../domain/profile.dart';
import 'client_profile_screen.dart';
import 'profile_providers.dart';

class DiscoverScreen extends ConsumerStatefulWidget {
  const DiscoverScreen({super.key});

  @override
  ConsumerState<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends ConsumerState<DiscoverScreen> {
  String _query = '';

  Future<void> _byCode() async {
    final code = await askText(context, context.l.enterCode, lines: 1);
    if (code == null || code.isEmpty || !mounted) return;
    await guard(context, () async {
      final found = await ref.read(dietitianRepositoryProvider).findByCode(code);
      if (!mounted) return;
      if (found == null) {
        context.toast(context.l.codeNotFound);
      } else {
        context.push(DietitianDetailScreen(id: found.id));
      }
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l.discover), actions: [
          TextButton.icon(
              onPressed: _byCode,
              icon: const Icon(Icons.key),
              label: Text(context.l.inviteCode)),
        ]),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search), hintText: context.l.search),
            ),
          ),
          Expanded(
            child: AsyncView(ref.watch(listedDietitiansProvider), (all) {
              final list = all.where((d) => d.matches(_query)).toList()
                ..sort((a, b) => b.rating.compareTo(a.rating));
              if (list.isEmpty) return const EmptyState(icon: Icons.search_off);
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: list.length,
                itemBuilder: (_, i) => _DietitianCard(list[i]),
              );
            }),
          ),
        ]),
      );
}

class _DietitianCard extends StatelessWidget {
  const _DietitianCard(this.d);
  final DietitianProfile d;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: Avatar(d.name, url: d.photoUrl, radius: 30),
          title: Row(children: [
            Flexible(child: Text(d.name)),
            const SizedBox(width: 4),
            const Icon(Icons.verified, size: 18, color: AppColors.sky),
          ]),
          subtitle: Text([d.title, d.city, ...d.specialties.take(3)]
              .where((s) => s.isNotEmpty)
              .join(' · ')),
          trailing: d.ratingCount == 0
              ? null
              : Text('★ ${d.rating.toStringAsFixed(1)} (${d.ratingCount})'),
          onTap: () => context.push(DietitianDetailScreen(id: d.id)),
        ),
      );
}

class DietitianDetailScreen extends ConsumerWidget {
  const DietitianDetailScreen({super.key, required this.id});
  final String id;

  Future<void> _request(
      BuildContext context, WidgetRef ref, DietitianProfile d) async {
    final me = ref.read(meProvider);
    final ready = await guard(context, () async {
      final health = await ref.read(healthRepositoryProvider).watch(me.id).first;
      // Explicit consent is required before any health data can be shared.
      if (!health.consent && context.mounted) {
        await context.push(const HealthFormScreen());
      }
    });
    if (!ready || !context.mounted) return;
    final health = await ref.read(healthRepositoryProvider).watch(me.id).first;
    if (!health.consent || !context.mounted) return;
    final intro = await askText(context, context.l.introMessage);
    if (intro == null || !context.mounted) return;
    await guard(
      context,
      () => ref.read(connectionRepositoryProvider).request(Connection(
            dietitianId: d.id,
            clientId: me.id,
            dietitianName: d.name,
            clientName: me.name,
            status: ConnectionStatus.pending,
            intro: intro,
          )),
      success: context.l.requestSent,
    );
  }

  Future<void> _review(BuildContext context, WidgetRef ref) async {
    final stars = await showDialog<int>(
      context: context,
      builder: (dialog) => SimpleDialog(title: Text(context.l.rate), children: [
        for (var s = 5; s >= 1; s--)
          SimpleDialogOption(
              onPressed: () => Navigator.pop(dialog, s),
              child: Text('★' * s,
                  style: const TextStyle(color: AppColors.coral, fontSize: 22))),
      ]),
    );
    if (stars == null || !context.mounted) return;
    final comment = await askText(context, context.l.comment);
    if (comment == null || !context.mounted) return;
    await guard(
        context,
        () => ref.read(moderationRepositoryProvider).review(
            id,
            Review(
                clientId: ref.read(meProvider).id,
                stars: stars,
                comment: comment)),
        success: context.l.saved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = (ref.watch(connectionsProvider).valueOrNull ?? [])
        .where((c) => c.dietitianId == id)
        .firstOrNull;
    final reviews = ref.watch(reviewsProvider(id)).valueOrNull ?? [];
    return AsyncView(ref.watch(dietitianProvider(id)), (d) {
      if (d == null) return const Scaffold(body: EmptyState());
      Widget list(String title, List<String> items) => items.isEmpty
          ? const SizedBox.shrink()
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SectionTitle(title),
              for (final item in items) Text('• $item'),
            ]);
      return Scaffold(
        appBar: AppBar(
            actions: [SafetyMenu(targetId: d.id, targetName: d.name)]),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          HeroHeader(
            title: d.name,
            subtitle: [d.title, d.city].where((s) => s.isNotEmpty).join(' · '),
            child: Row(children: [
              Avatar(d.name, url: d.photoUrl, radius: 36),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  '★ ${d.rating.toStringAsFixed(1)} (${d.ratingCount})\n'
                  '${context.l.experience}: ${d.experienceYears}',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ]),
          ),
          if (d.bio.isNotEmpty) ...[SectionTitle(context.l.bio), Text(d.bio)],
          list(context.l.education, d.education),
          list(context.l.certificates, d.certificates),
          list(context.l.specialties, d.specialties),
          list(context.l.languages, d.languages),
          if (d.showPhone && d.phone.isNotEmpty)
            ListTile(
                leading: const Icon(Icons.phone),
                title: Text(d.phone),
                onTap: () => launchUrl(Uri(scheme: 'tel', path: d.phone))),
          const SizedBox(height: 16),
          if ((connection == null ||
                  connection.status == ConnectionStatus.ended) &&
              d.accepting)
            FilledButton.icon(
                onPressed: () => _request(context, ref, d),
                icon: const Icon(Icons.person_add),
                label: Text(context.l.requestConnect)),
          if (connection?.status == ConnectionStatus.pending)
            OutlinedButton(
                onPressed: () => guard(
                    context,
                    () => ref
                        .read(connectionRepositoryProvider)
                        .remove(connection!.id)),
                child: Text('${context.l.requestSent} · ${context.l.cancel}')),
          if (connection?.isActive ?? false) ...[
            FilledButton.icon(
                onPressed: () => context.push(ChatScreen(connection: connection!)),
                icon: const Icon(Icons.chat),
                label: Text(context.l.chats)),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
                onPressed: () => bookAppointment(context, ref, connection!),
                icon: const Icon(Icons.event_available),
                label: Text(context.l.bookAppointment)),
            TextButton(
                onPressed: () => guard(
                    context,
                    () => ref
                        .read(connectionRepositoryProvider)
                        .setStatus(connection!.id, ConnectionStatus.ended)),
                child: Text(context.l.endConnection)),
          ],
          SectionTitle(context.l.reviews,
              trailing: connection == null ||
                      connection.status == ConnectionStatus.pending
                  ? null
                  : TextButton(
                      onPressed: () => _review(context, ref),
                      child: Text(context.l.rate))),
          for (final r in reviews)
            Card(
              child: ListTile(
                title: Text('★' * r.stars,
                    style: const TextStyle(color: AppColors.coral)),
                subtitle: Text(r.comment),
              ),
            ),
        ]),
      );
    });
  }
}
