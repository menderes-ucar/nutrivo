import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/gen/app_localizations.dart';
import 'theme.dart';

extension ContextX on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this);
  ThemeData get theme => Theme.of(this);
  void toast(String text) =>
      ScaffoldMessenger.of(this).showSnackBar(SnackBar(content: Text(text)));
  Future<T?> push<T>(Widget page) =>
      Navigator.of(this).push<T>(MaterialPageRoute(builder: (_) => page));
}

/// Runs an action and reports failure to the user. Returns true on success.
Future<bool> guard(BuildContext context, Future<void> Function() action,
    {String? success}) async {
  try {
    await action();
    if (context.mounted && success != null) context.toast(success);
    return true;
  } catch (e, s) {
    debugPrint('$e\n$s');
    if (context.mounted) context.toast(context.l.errorGeneric);
    return false;
  }
}

class AsyncView<T> extends StatelessWidget {
  const AsyncView(this.value, this.builder, {super.key});
  final AsyncValue<T> value;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) => value.when(
        data: builder,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) {
          debugPrint('$e');
          return Center(child: Text(context.l.errorGeneric));
        },
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, this.icon = Icons.eco_outlined});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: context.theme.colorScheme.outline),
            const SizedBox(height: 12),
            Text(context.l.empty, textAlign: TextAlign.center),
          ]),
        ),
      );
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.url = '', this.radius = 24});
  final String name, url;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.lime,
        foregroundColor: AppColors.deep,
        backgroundImage: url.isEmpty ? null : NetworkImage(url),
        child: url.isEmpty
            ? Text(name.isEmpty ? '?' : name.characters.first.toUpperCase())
            : null,
      );
}

class HeroHeader extends StatelessWidget {
  const HeroHeader({super.key, required this.title, this.subtitle, this.child});
  final String title;
  final String? subtitle;
  final Widget? child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: const LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [AppColors.deep, AppColors.emerald],
          ),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: context.theme.textTheme.headlineSmall
                  ?.copyWith(color: Colors.white, fontWeight: FontWeight.w800)),
          if (subtitle != null)
            Text(subtitle!, style: const TextStyle(color: AppColors.lime)),
          if (child != null) ...[const SizedBox(height: 16), child!],
        ]),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Row(children: [
          Expanded(
              child: Text(text,
                  style: context.theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700))),
          if (trailing != null) trailing!,
        ]),
      );
}

Future<String?> askText(BuildContext context, String title,
    {String initial = '', int lines = 3}) {
  var text = initial;
  return showDialog<String>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        minLines: 1,
        maxLines: lines,
        maxLength: 1000,
        onChanged: (v) => text = v,
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(dialog), child: Text(context.l.cancel)),
        FilledButton(
            onPressed: () => Navigator.pop(dialog, text.trim()),
            child: Text(context.l.save)),
      ],
    ),
  );
}
