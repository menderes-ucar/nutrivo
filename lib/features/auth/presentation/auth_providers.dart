import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers.dart';
import '../data/firebase_auth_repository.dart';
import '../domain/auth.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) =>
    FirebaseAuthRepository(ref.watch(authSdkProvider),
        ref.watch(firestoreProvider), ref.watch(functionsProvider)));

final sessionProvider = StreamProvider<Session?>(
    (ref) => ref.watch(authRepositoryProvider).watchSession());

final accountProvider = StreamProvider<Account?>((ref) {
  final uid = ref.watch(sessionProvider).valueOrNull?.uid;
  if (uid == null) return Stream.value(null);
  return ref.watch(authRepositoryProvider).watchAccount(uid);
});

/// The signed-in account. Keeps the last value so that screens which are being
/// torn down during sign-out never observe null.
class MeNotifier extends Notifier<Account> {
  @override
  Account build() {
    ref.listen(accountProvider, (_, next) {
      final account = next.valueOrNull;
      if (account != null) state = account;
    });
    return ref.read(accountProvider).requireValue!;
  }
}

final meProvider = NotifierProvider<MeNotifier, Account>(MeNotifier.new);

/// Holds the gate on the auth screen while a sign-in is still being validated.
final authBusyProvider = StateProvider((_) => false);
