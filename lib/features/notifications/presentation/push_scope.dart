import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../../../core/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/push_service.dart';

final pushServiceProvider = Provider((ref) =>
    PushService(FirebaseMessaging.instance, ref.watch(firestoreProvider)));

/// Payload of the last tapped notification, consumed by the home shell.
final tappedNotificationProvider =
    StateProvider<Map<String, dynamic>?>((_) => null);

/// Registers the device and keeps the server informed of the user's language and
/// UTC offset, so pushes arrive translated and at a sensible local hour.
class PushScope extends ConsumerStatefulWidget {
  const PushScope({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<PushScope> createState() => _PushScopeState();
}

class _PushScopeState extends ConsumerState<PushScope> {
  final _subs = <StreamSubscription<Object?>>[];
  String? _locale;

  @override
  void initState() {
    super.initState();
    final push = ref.read(pushServiceProvider);
    final uid = ref.read(meProvider).id;
    push.register(uid);
    void opened(RemoteMessage m) {
      if (mounted) ref.read(tappedNotificationProvider.notifier).state = m.data;
    }

    // Cold start from a notification, then taps while running in background.
    FirebaseMessaging.instance.getInitialMessage().then((m) {
      if (m != null) opened(m);
    });
    _subs.add(FirebaseMessaging.onMessageOpenedApp.listen(opened));
    _subs.add(push.tokenRefresh.listen((t) => push.save(uid, t)));
    _subs.add(FirebaseMessaging.onMessage.listen((m) {
      final n = m.notification;
      // iOS already shows a system banner in the foreground.
      if (n != null && mounted && Theme.of(context).platform != TargetPlatform.iOS) {
        context.toast('${n.title ?? ''}\n${n.body ?? ''}');
      }
    }));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).languageCode;
    if (locale == _locale) return;
    _locale = locale;
    ref.read(authRepositoryProvider).updatePreferences(ref.read(meProvider).id, {
      'locale': locale,
      'utcOffsetMinutes': DateTime.now().timeZoneOffset.inMinutes,
    }).catchError((Object e) => debugPrint('$e'));
  }

  @override
  void dispose() {
    for (final s in _subs) {
      s.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
