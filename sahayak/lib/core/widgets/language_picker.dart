import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import 'common.dart';

Future<void> showLanguageSheet(BuildContext context, WidgetRef ref) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => const _LanguageSelectionScreen(),
    ),
  );
}

class _LanguageSelectionScreen extends ConsumerWidget {
  const _LanguageSelectionScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(languageProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Choose your language')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            for (final language in supportedLanguages)
              ListTile(
                title: Text(language.nativeName),
                subtitle: language.code == 'en' ? null : Text(language.name),
                trailing: language.code == current
                    ? const Icon(Icons.check_circle, color: AppColors.primary)
                    : null,
                onTap: () async {
                  await ref.read(languageProvider.notifier).set(language.code);
                  if (context.mounted) Navigator.pop(context);
                },
              ),
          ],
        ),
      ),
    );
  }
}

/// Menu row that opens the language picker.
class LanguageMenuRow extends ConsumerWidget {
  const LanguageMenuRow({super.key, this.showDivider = true});
  final bool showDivider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(languageProvider);
    final name =
        supportedLanguages.firstWhere((l) => l.code == code).nativeName;
    return MenuRow(
      icon: Icons.translate,
      title: 'Language',
      subtitle: name,
      showDivider: showDivider,
      onTap: () => showLanguageSheet(context, ref),
    );
  }
}
