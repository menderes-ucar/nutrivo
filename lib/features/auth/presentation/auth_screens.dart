import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../settings/presentation/settings_screen.dart';
import '../domain/auth.dart';
import 'auth_providers.dart';

class RoleScreen extends StatelessWidget {
  const RoleScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [AppColors.deep, AppColors.emerald],
            ),
          ),
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.all(24), children: [
              const Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: LanguageButton(color: Colors.white)),
              const SizedBox(height: 24),
              const Icon(Icons.eco_rounded, size: 72, color: AppColors.lime),
              const Text('Nutrivo',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 44,
                      fontWeight: FontWeight.w900,
                      color: Colors.white)),
              Text(context.l.appTagline,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.lime, fontSize: 16)),
              const SizedBox(height: 40),
              Text(context.l.chooseRole,
                  style: const TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 12),
              _RoleCard(UserRole.client, Icons.restaurant_menu,
                  context.l.roleClient, context.l.roleClientDesc),
              _RoleCard(UserRole.dietitian, Icons.medical_services_outlined,
                  context.l.roleDietitian, context.l.roleDietitianDesc),
            ]),
          ),
        ),
      );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard(this.role, this.icon, this.title, this.description);
  final UserRole role;
  final IconData icon;
  final String title, description;

  @override
  Widget build(BuildContext context) => Card(
        color: context.theme.colorScheme.surface,
        child: ListTile(
          contentPadding: const EdgeInsets.all(18),
          leading: CircleAvatar(
              radius: 28,
              backgroundColor:
                  role == UserRole.client ? AppColors.lime : AppColors.coral,
              child: Icon(icon, color: AppColors.deep)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
          subtitle: Text(description),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push(AuthScreen(role: role)),
        ),
      );
}

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key, required this.role});
  final UserRole role;

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final repo = ref.read(authRepositoryProvider);
    final busy = ref.read(authBusyProvider.notifier);
    // Captured before the await: the gate may replace this screen.
    final l = context.l;
    busy.state = true;
    try {
      final email = _email.text.trim();
      if (_register) {
        await repo.register(_name.text.trim(), email, _password.text, widget.role);
      } else {
        await repo.signIn(email, _password.text, widget.role);
      }
    } on WrongRoleException {
      messengerKey.currentState?.showSnackBar(SnackBar(content: Text(l.wrongRole)));
    } on FirebaseAuthException catch (e) {
      messengerKey.currentState
          ?.showSnackBar(SnackBar(content: Text(e.message ?? l.errorGeneric)));
    } catch (_) {
      messengerKey.currentState
          ?.showSnackBar(SnackBar(content: Text(l.errorGeneric)));
    } finally {
      busy.state = false;
    }
  }

  String? _required(String? v) =>
      (v ?? '').trim().isEmpty ? context.l.required : null;

  @override
  Widget build(BuildContext context) {
    final busy = ref.watch(authBusyProvider);
    return Scaffold(
      appBar: AppBar(
          title: Text(widget.role == UserRole.client
              ? context.l.roleClient
              : context.l.roleDietitian)),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          HeroHeader(
              title: _register ? context.l.register : context.l.login,
              subtitle: context.l.appTagline),
          const SizedBox(height: 20),
          if (_register) ...[
            TextFormField(
                controller: _name,
                validator: _required,
                maxLength: 80,
                decoration: InputDecoration(labelText: context.l.fullName)),
            const SizedBox(height: 4),
          ],
          TextFormField(
              controller: _email,
              validator: _required,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: context.l.email)),
          const SizedBox(height: 12),
          TextFormField(
              controller: _password,
              validator: _required,
              obscureText: true,
              decoration: InputDecoration(labelText: context.l.password)),
          const SizedBox(height: 20),
          FilledButton(
              onPressed: busy ? null : _submit,
              child: Text(_register ? context.l.register : context.l.login)),
          TextButton(
              onPressed: () => setState(() => _register = !_register),
              child: Text(_register ? context.l.login : context.l.register)),
          if (!_register)
            TextButton(
              onPressed: () {
                final email = _email.text.trim();
                if (email.isEmpty) return;
                guard(context,
                    () => ref.read(authRepositoryProvider).resetPassword(email),
                    success: context.l.resetSent);
              },
              child: Text(context.l.forgotPassword),
            ),
        ]),
      ),
    );
  }
}

class ProvisioningScreen extends ConsumerWidget {
  const ProvisioningScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            TextButton(
                onPressed: () => ref.read(authRepositoryProvider).signOut(),
                child: Text(context.l.logout)),
          ]),
        ),
      );
}

class BannedScreen extends ConsumerWidget {
  const BannedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.block, size: 64, color: AppColors.coral),
            const SizedBox(height: 12),
            Text(context.l.banned),
            TextButton(
                onPressed: () => ref.read(authRepositoryProvider).signOut(),
                child: Text(context.l.logout)),
          ]),
        ),
      );
}
