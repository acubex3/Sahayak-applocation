import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/brand_loader.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../sahayak/work_gallery.dart';

const _maxMedia = 10;

/// Lets a Sahayak write their About text and skills and manage photos/videos of previous work.
class WorkProfileScreen extends ConsumerStatefulWidget {
  const WorkProfileScreen({super.key});

  @override
  ConsumerState<WorkProfileScreen> createState() => _WorkProfileScreenState();
}

class _WorkProfileScreenState extends ConsumerState<WorkProfileScreen> {
  final _about = TextEditingController();
  final _skills = TextEditingController();
  bool _seeded = false;
  bool _busy = false;
  String _busyMessage = '';

  @override
  void dispose() {
    _about.dispose();
    _skills.dispose();
    super.dispose();
  }

  Future<void> _run(String message, Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _busyMessage = message;
    });
    try {
      await action();
    } on AppException catch (e) {
      if (mounted) showToast(context, e.message);
    } catch (_) {
      if (mounted) showToast(context, 'Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _saveAbout(String id) => _run('Saving...', () async {
        await ref.read(apiClientProvider).put('/sahayaks/me/about', body: {
          'about': _about.text.trim(),
          'skills': [
            for (final s in _skills.text.split(','))
              if (s.trim().isNotEmpty) s.trim(),
          ],
        });
        ref.invalidate(sahayakProvider(id));
        if (mounted) showToast(context, 'Profile saved. Clients can now see it.');
      });

  Future<void> _addMedia(String id) async {
    final picked = await FilePicker.pickFile(type: FileType.media);
    if (picked == null || picked.path == null || !mounted) return;
    await _run('Uploading...', () async {
      await ref.read(apiClientProvider).postFile('/sahayaks/me/media', filePath: picked.path!);
      ref.invalidate(sahayakProvider(id));
      if (mounted) showToast(context, 'Added to your previous work.');
    });
  }

  Future<void> _remove(String id, WorkMedia item) => _run('Removing...', () async {
        await ref.read(apiClientProvider).delete('/sahayaks/me/media/${item.id}');
        ref.invalidate(sahayakProvider(id));
      });

  @override
  Widget build(BuildContext context) {
    final id = ref.watch(sessionProvider).id;
    final async = ref.watch(sahayakProvider(id));
    final sahayak = async.valueOrNull;
    if (sahayak != null && !_seeded) {
      _seeded = true;
      _about.text = sahayak.about;
      _skills.text = sahayak.skills.join(', ');
    }
    return Scaffold(
      body: LoadingOverlay(
        visible: _busy,
        message: _busyMessage,
        child: ScrollPage(
          children: [
            const PageHeader(title: 'About & Previous Work'),
            if (sahayak == null)
              Padding(
                padding: const EdgeInsets.only(top: 80),
                child: Center(
                  child: async.hasError
                      ? Column(
                          children: [
                            const Text(
                              'Your listing is not live yet. Accept your listing first, then add your work.',
                              textAlign: TextAlign.center,
                              style: AppText.body,
                            ),
                            TextButton(
                              onPressed: () => ref.invalidate(sahayakProvider(id)),
                              child: const Text('Retry'),
                            ),
                          ],
                        )
                      : const BrandLoader(message: 'Loading...'),
                ),
              )
            else ...[
              const SectionHeader('About you'),
              AppTextField(
                hint: 'Tell clients about your experience and work',
                controller: _about,
                maxLines: 4,
                maxLength: 600,
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Skills, separated by commas (e.g. Wiring, Fan repair)',
                icon: Icons.build_outlined,
                controller: _skills,
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              AppButton(label: 'Save About & Skills', onPressed: () => _saveAbout(id)),
              SectionHeader(
                'Previous work',
                trailing: Text('${sahayak.media.length}/$_maxMedia', style: AppText.caption),
              ),
              const Text(
                'Show clients your best work. Photos up to 5 MB (max 10), videos up to 25 MB (max 3).',
                style: AppText.caption,
              ),
              const SizedBox(height: 10),
              if (sahayak.media.isNotEmpty)
                WorkGallery(media: sahayak.media, onRemove: (m) => _remove(id, m)),
              const SizedBox(height: 12),
              AppButton(
                label: 'Add photo or video',
                icon: Icons.add_a_photo_outlined,
                variant: AppButtonVariant.outline,
                onPressed: () => _addMedia(id),
              ),
              const SizedBox(height: 4),
              const Text(
                'Everything you add is visible to clients before they book you.',
                style: TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
