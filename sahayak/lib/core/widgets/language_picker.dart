// import 'package:flutter/material.dart' hide Text;
// import 'package:flutter_riverpod/flutter_riverpod.dart';

// import '../l10n/l10n.dart';
// import '../theme/app_colors.dart';
// import 'common.dart';

// Future<void> showLanguageSheet(BuildContext context, WidgetRef ref) async {
//   await Navigator.of(context).push<void>(
//     MaterialPageRoute<void>(
//       fullscreenDialog: true,
//       builder: (_) => const _LanguageSelectionScreen(),
//     ),
//   );
// }

// class _LanguageSelectionScreen extends ConsumerWidget {
//   const _LanguageSelectionScreen();

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final current = ref.watch(languageProvider);
//     return Scaffold(
//       appBar: AppBar(title: const Text('Choose your language')),
//       body: SafeArea(
//         child: ListView(
//           padding: const EdgeInsets.symmetric(vertical: 8),
//           children: [
//             for (final language in supportedLanguages)
//               ListTile(
//                 title: Text(language.nativeName),
//                 subtitle: language.code == 'en' ? null : Text(language.name),
//                 trailing: language.code == current
//                     ? const Icon(Icons.check_circle, color: AppColors.primary)
//                     : null,
//                 onTap: () async {
//                   await ref.read(languageProvider.notifier).set(language.code);
//                   if (context.mounted) Navigator.pop(context);
//                 },
//               ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// /// Menu row that opens the language picker.
// class LanguageMenuRow extends ConsumerWidget {
//   const LanguageMenuRow({super.key, this.showDivider = true});
//   final bool showDivider;

//   @override
//   Widget build(BuildContext context, WidgetRef ref) {
//     final code = ref.watch(languageProvider);
//     final name =
//         supportedLanguages.firstWhere((l) => l.code == code).nativeName;
//     return MenuRow(
//       icon: Icons.translate,
//       title: 'Language',
//       subtitle: name,
//       showDivider: showDivider,
//       onTap: () => showLanguageSheet(context, ref),
//     );
//   }
// }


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
      backgroundColor: const Color(0xFFF7F9F7),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Language',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: Color(0xFF202820),
          ),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          children: [
            const Text(
              'Choose your preferred language',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w700,
                color: Color(0xFF202820),
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Select a language to use throughout the app.',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF777F77),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 26),

            for (final language in supportedLanguages) ...[
              _LanguageCard(
                name: language.nativeName,
                subtitle: language.code == 'en' ? null : language.name,
                selected: language.code == current,
                onTap: () async {
                  await ref
                      .read(languageProvider.notifier)
                      .set(language.code);

                  if (context.mounted) {
                    Navigator.pop(context);
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.name,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String name;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? const Color(0xFFEAF4EC) : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primary
                  : const Color(0xFFE9EDE9),
              width: selected ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF202820),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xFF858D85),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                selected
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                size: 23,
                color: selected
                    ? AppColors.primary
                    : const Color(0xFFD5DBD5),
              ),
            ],
          ),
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

