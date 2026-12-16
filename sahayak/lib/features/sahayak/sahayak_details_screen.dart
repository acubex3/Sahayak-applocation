import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/auth_prompt.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';
import 'work_gallery.dart';

String _lastSeenLabel(DateTime lastSeen) {
  final diff = DateTime.now().difference(lastSeen);
  if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
  if (diff.inHours < 24) return '${diff.inHours}h ago';
  if (diff.inDays == 1) return 'yesterday';
  return '${diff.inDays}d ago';
}

class SahayakDetailsScreen extends ConsumerStatefulWidget {
  const SahayakDetailsScreen({super.key, required this.sahayakId});
  final String sahayakId;

  @override
  ConsumerState<SahayakDetailsScreen> createState() =>
      _SahayakDetailsScreenState();
}

class _SahayakDetailsScreenState extends ConsumerState<SahayakDetailsScreen> {
  int _rate = 0;

  void _book(Sahayak s) {
    if (ref.read(sessionProvider).isGuest) {
      showAuthPrompt(
        context,
        message:
            'Sign in or register to book a Sahayak. You can keep browsing without an account.',
      );
    } else {
      context.push('/book/${s.id}?rate=$_rate');
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(sahayakProvider(widget.sahayakId));
    final sahayak = value.valueOrNull;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: PageHeader(
                title: 'Sahayak Details',
                trailing: Consumer(
                  builder: (context, ref, _) {
                    final isFav = (ref.watch(favouritesProvider).valueOrNull ??
                            const <String>{})
                        .contains(widget.sahayakId);
                    return CircleIconButton(
                      icon: isFav ? Icons.favorite : Icons.favorite_border,
                      fg: isFav ? AppColors.error : AppColors.text,
                      semanticLabel: isFav
                          ? 'Remove from favourites'
                          : 'Add to favourites',
                      onTap: () {
                        if (ref.read(sessionProvider).isGuest) {
                          showAuthPrompt(
                            context,
                            message:
                                'Sign in to save Sahayaks to your favourites.',
                          );
                          return;
                        }
                        runUserAction(
                          context,
                          () => ref
                              .read(favouritesProvider.notifier)
                              .toggle(widget.sahayakId),
                        );
                      },
                    );
                  },
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  AsyncBody<Sahayak>(
                    value: value,
                    onRetry: () =>
                        ref.invalidate(sahayakProvider(widget.sahayakId)),
                    skeletonCount: 4,
                    skeletonHeight: 110,
                    builder: (s) => _Body(
                      sahayak: s,
                      selectedRate: _rate,
                      onRate: (i) => setState(() => _rate = i),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: sahayak == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sahayak.rates.isEmpty
                              ? 'No services available'
                              : 'Service price',
                          style: AppText.caption,
                        ),
                        if (sahayak.rates.isNotEmpty)
                          Text(
                            rupees(
                              sahayak
                                  .rates[
                                      _rate.clamp(0, sahayak.rates.length - 1)]
                                  .price,
                            ),
                            style: AppText.mono(size: 18),
                          ),
                      ],
                    ),
                    const Spacer(),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 150,
                      child: AppButton(
                        label: 'Book Sahayak',
                        height: 46,
                        onPressed: () => sahayak.rates.isEmpty
                            ? showToast(
                                context,
                                '${sahayak.name} has no approved service price yet. Please check back soon.',
                              )
                            : _book(sahayak),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.sahayak,
    required this.selectedRate,
    required this.onRate,
  });
  final Sahayak sahayak;
  final int selectedRate;
  final ValueChanged<int> onRate;

  Widget _stat(String top, String bottom, {Color? color}) => Expanded(
        child: Column(
          children: [
            Text(
              top,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color ?? AppColors.text,
              ),
            ),
            const SizedBox(height: 2),
            Text(bottom, style: AppText.caption),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = sahayak;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SoftCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  AvatarCircle(name: s.name, size: 64, photoPath: s.photoPath),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                s.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (s.verified) ...[
                              const SizedBox(width: 5),
                              const VerifiedTick(size: 16),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${s.title} · ${s.experienceYears} yrs exp',
                          style: AppText.body,
                        ),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 13,
                              color: AppColors.accent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '${s.rating} (${s.reviewCount}) · ${s.distanceLabel}',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: s.online
                                    ? AppColors.success
                                    : AppColors.muted,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              s.online
                                  ? 'Online'
                                  : s.lastSeenAt == null
                                      ? 'Availability unknown'
                                      : 'Last seen ${_lastSeenLabel(s.lastSeenAt!)}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: s.online
                                    ? AppColors.success
                                    : AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(height: 1, color: AppColors.border),
              ),
              Row(
                children: [
                  _stat('${s.jobsDone}', 'Jobs done'),
                  _stat('Verified', 'ID checked', color: AppColors.success),
                ],
              ),
            ],
          ),
        ),
        const SectionHeader('About & Skills'),
        SoftCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                s.about.isEmpty
                    ? '${s.name} offers ${s.title.toLowerCase()} services.'
                    : s.about,
                style: AppText.body.copyWith(color: AppColors.text),
              ),
              if (s.skills.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final k in s.skills) Tag(k)],
                ),
              ],
            ],
          ),
        ),
        if (s.media.isNotEmpty) ...[
          SectionHeader(
            'Previous Work',
            trailing: Text('${s.media.length} items', style: AppText.caption),
          ),
          WorkGallery(media: s.media),
        ],
        const SectionHeader('Transparent Rates'),
        if (s.rates.isEmpty)
          const Text(
            'No approved service prices yet. Please check back later.',
            style: AppText.caption,
          ),
        for (var i = 0; i < s.rates.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              button: true,
              selected: i == selectedRate,
              label: '${s.rates[i].name}, ${rupees(s.rates[i].price)}',
              child: SoftCard(
                radius: AppRadius.md,
                color: i == selectedRate ? AppColors.chip : Colors.white,
                borderColor:
                    i == selectedRate ? AppColors.primary : AppColors.border,
                onTap: () => onRate(i),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.rates[i].name, style: AppText.title),
                          const SizedBox(height: 2),
                          Text(s.rates[i].description, style: AppText.caption),
                        ],
                      ),
                    ),
                    Text(
                      rupees(s.rates[i].price),
                      style: AppText.mono(size: 13),
                    ),
                  ],
                ),
              ),
            ),
          ),
        SectionHeader(
          'Recent Reviews',
          trailing: Text('${s.reviewCount} reviews', style: AppText.caption),
        ),
        for (final r in s.reviews)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SoftCard(
              radius: AppRadius.md,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 19,
                        backgroundColor: AppColors.successBg,
                        child: Text(
                          r.author.isEmpty ? '?' : r.author[0].toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(r.author, style: AppText.title),
                            Text(r.when, style: AppText.caption),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successBg,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star,
                                size: 14, color: AppColors.accent),
                            const SizedBox(width: 3),
                            Text(
                              r.rating
                                  .toStringAsFixed(r.rating % 1 == 0 ? 0 : 1),
                              style: AppText.label.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.panel,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Text(r.text, style: AppText.body),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
