import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import 'common.dart';

Future<void> showLanguageSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Consumer(
        builder: (ctx, ref, _) {
          final current = ref.watch(languageProvider);
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text(
                  'Choose your language',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              for (final l in supportedLanguages)
                ListTile(
                  title: Text(l.nativeName),
                  subtitle: l.code == 'en' ? null : Text(l.name),
                  trailing: l.code == current
                      ? const Icon(Icons.check_circle, color: AppColors.primary)
                      : null,
                  onTap: () async {
                    await ref.read(languageProvider.notifier).set(l.code);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
            ],
          );
        },
      ),
    ),
  );
}

/// Menu row that opens the language picker.
class LanguageMenuRow extends ConsumerWidget {
  const LanguageMenuRow({super.key, this.showDivider = true});
  final bool showDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(languageProvider);
    final name = supportedLanguages.firstWhere((l) => l.code == code).nativeName;
    return MenuRow(
      icon: Icons.translate,
      title: 'Language',
      subtitle: name,
      showDivider: showDivider,
      onTap: () => showLanguageSheet(context, ref),
    );
  }
}
