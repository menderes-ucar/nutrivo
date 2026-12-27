import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme.dart';
import '../../../core/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../meals/presentation/meals_screen.dart';
import '../../settings/presentation/settings_screen.dart';
import '../domain/profile.dart';
import 'profile_providers.dart';

class DietitianProfileScreen extends ConsumerWidget {
  const DietitianProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = ref.watch(meProvider).id;
    return Scaffold(
      appBar: AppBar(title: Text(context.l.profile), actions: [
        IconButton(
            tooltip: context.l.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push(const SettingsScreen())),
      ]),
      body: AsyncView(ref.watch(dietitianProvider(id)),
          (d) => d == null ? const EmptyState() : _ProfileForm(d)),
    );
  }
}

class _ProfileForm extends ConsumerStatefulWidget {
  const _ProfileForm(this.profile);
  final DietitianProfile profile;

  @override
  ConsumerState<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends ConsumerState<_ProfileForm> {
  late final DietitianProfile p = widget.profile;
  late final _values = <String, String>{
    'name': p.name,
    'title': p.title,
    'bio': p.bio,
    'city': p.city,
    'phone': p.phone,
    'experience': '${p.experienceYears}',
    'education': p.education.join('\n'),
    'certificates': p.certificates.join('\n'),
    'specialties': p.specialties.join('\n'),
    'languages': p.languages.join('\n'),
  };
  late bool _showPhone = p.showPhone;
  late bool _accepting = p.accepting;

  Widget _field(String key, String label, {bool list = false, int lines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          initialValue: _values[key],
          onChanged: (v) => _values[key] = v,
          minLines: lines,
          maxLines: list ? 8 : lines,
          decoration: InputDecoration(
              labelText: label, helperText: list ? context.l.onePerLine : null),
        ),
      );

  List<String> _lines(String key) => _values[key]!
      .split('\n')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  Future<void> _save() async {
    final name = _values['name']!.trim();
    if (name.isEmpty) return context.toast(context.l.required);
    await guard(
      context,
      () => ref.read(dietitianRepositoryProvider).save(DietitianProfile(
            id: p.id,
            name: name,
            title: _values['title']!.trim(),
            bio: _values['bio']!.trim(),
            city: _values['city']!.trim(),
            phone: _values['phone']!.trim(),
            showPhone: _showPhone,
            accepting: _accepting,
            experienceYears: int.tryParse(_values['experience']!.trim()) ?? 0,
            education: _lines('education'),
            certificates: _lines('certificates'),
            specialties: _lines('specialties'),
            languages: _lines('languages'),
          )),
      success: context.l.saved,
    );
  }

  Future<void> _upload(
      Future<void> Function(String, Uint8List) upload) async {
    final bytes = await pickImage();
    if (bytes == null || !mounted) return;
    await guard(context, () => upload(p.id, bytes), success: context.l.saved);
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.read(dietitianRepositoryProvider);
    final approved = p.verification == Verification.approved;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Center(
        child: InkWell(
          onTap: () => _upload(repo.uploadPhoto),
          child: Avatar(p.name, url: p.photoUrl, radius: 48),
        ),
      ),
      Card(
        child: ListTile(
          leading: Icon(approved ? Icons.verified : Icons.hourglass_top,
              color: approved ? AppColors.sky : AppColors.coral),
          title: Text(approved ? context.l.verified : context.l.verifyPending),
          trailing: approved
              ? null
              : TextButton(
                  onPressed: () => _upload(repo.uploadDocument),
                  child: Text(context.l.uploadDocument)),
        ),
      ),
      Card(
        child: ListTile(
          title: Text(context.l.inviteCode),
          subtitle: Text(p.inviteCode,
              style: const TextStyle(
                  fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 3)),
          trailing: const Icon(Icons.copy),
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: p.inviteCode));
            if (context.mounted) context.toast(context.l.saved);
          },
        ),
      ),
      const SizedBox(height: 12),
      _field('name', context.l.fullName),
      _field('title', context.l.title),
      _field('bio', context.l.bio, lines: 4),
      _field('education', context.l.education, list: true),
      _field('certificates', context.l.certificates, list: true),
      _field('specialties', context.l.specialties, list: true),
      _field('languages', context.l.languages, list: true),
      _field('experience', context.l.experience),
      _field('city', context.l.city),
      _field('phone', context.l.phone),
      SwitchListTile(
          value: _showPhone,
          onChanged: (v) => setState(() => _showPhone = v),
          title: Text(context.l.showPhone)),
      SwitchListTile(
          value: _accepting,
          onChanged: (v) => setState(() => _accepting = v),
          title: Text(context.l.accepting)),
      FilledButton(onPressed: _save, child: Text(context.l.save)),
    ]);
  }
}
