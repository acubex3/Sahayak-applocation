import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_loader.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

/// Horizontal strip of a Sahayak's previous work. Photos open full screen, videos open in the phone's player.
class WorkGallery extends ConsumerWidget {
  const WorkGallery({super.key, required this.media, this.onRemove});

  final List<WorkMedia> media;
  final void Function(WorkMedia item)? onRemove;

  Future<void> _open(BuildContext context, WidgetRef ref, WorkMedia item) async {
    if (!item.isVideo) {
      await showDialog<void>(
        context: context,
        builder: (_) => Dialog.fullscreen(
          backgroundColor: Colors.black,
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  child: Image.network(item.url, fit: BoxFit.contain),
                ),
              ),
              Positioned(
                top: 40,
                right: 12,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }
    final api = ref.read(apiClientProvider);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: BrandLoader(message: 'Loading video...')),
    );
    try {
      final bytes = await api.getBytes(item.url.substring(api.baseUrl.length));
      final file = File('${Directory.systemTemp.path}/work-${item.id}.mp4');
      await file.writeAsBytes(bytes, flush: true);
      if (context.mounted) Navigator.pop(context);
      final result = await OpenFilex.open(file.path);
      if (result.type != ResultType.done && context.mounted) {
        showToast(context, 'No video player found on this device.');
      }
    } on AppException catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        showToast(context, e.message);
      }
    } catch (_) {
      if (context.mounted) {
        Navigator.pop(context);
        showToast(context, 'Could not play the video.');
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: media.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) {
          final item = media[i];
          return GestureDetector(
            onTap: () => _open(context, ref, item),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 112,
                height: 112,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    item.isVideo
                        ? Container(
                            color: AppColors.chip,
                            child: const Icon(
                              Icons.play_circle_fill,
                              size: 44,
                              color: AppColors.primary,
                            ),
                          )
                        : Image.network(
                            item.url,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              color: AppColors.chip,
                              child: const Icon(Icons.broken_image_outlined),
                            ),
                          ),
                    if (onRemove != null)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: () => onRemove!(item),
                          child: const CircleAvatar(
                            radius: 12,
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.close, size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
