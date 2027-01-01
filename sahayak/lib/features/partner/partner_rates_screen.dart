import 'package:flutter/material.dart' hide Text;
import 'package:flutter/services.dart';
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/providers.dart';
import '../booking/booking_widgets.dart';

class _Rate {
  const _Rate(
    this.title,
    this.subtitle,
    this.price,
    this.id, {
    this.isPending = false,
  });
  factory _Rate.fromJson(Map<String, dynamic> json, {bool isPending = false}) =>
      _Rate(
        json['title'] as String,
        json['subtitle'] as String,
        (json['price'] as num).toInt(),
        json['id']?.toString(),
        isPending: isPending,
      );
  final String title;
  final String subtitle;
  final int price;
  final String? id;
  final bool isPending;
}

class _Rates {
  const _Rates(this.approved, this.pending);
  final List<_Rate> approved;
  final List<_Rate> pending;
}

class _RateDraft {
  const _RateDraft({
    required this.title,
    required this.subtitle,
    required this.price,
  });

  final String title;
  final String subtitle;
  final int price;
}

final _ratesProvider = FutureProvider.autoDispose<_Rates>((ref) async {
  ref.watch(sessionProvider.select((session) => session.id));
  final response = await ref.read(apiClientProvider).get(ApiEndpoints.myRates);
  final data = response['data'] as Map<String, dynamic>;
  List<_Rate> parse(String key) => [
    for (final item in data[key] as List)
      _Rate.fromJson(item as Map<String, dynamic>, isPending: key == 'pending'),
  ];
  return _Rates(parse('approved'), parse('pending'));
});

class PartnerRatesScreen extends ConsumerStatefulWidget {
  const PartnerRatesScreen({super.key});
  @override
  ConsumerState<PartnerRatesScreen> createState() => _PartnerRatesScreenState();
}

class _PartnerRatesScreenState extends ConsumerState<PartnerRatesScreen> {
  bool _saving = false;

  Future<void> _approveRate(_Rate rate) async {
    final id = rate.id;
    if (_saving || id == null) return;
    setState(() => _saving = true);
    final success = await runBookingAction(context, () async {
      await ref.read(apiClientProvider).post(ApiEndpoints.acceptRate(id));
      ref.invalidate(_ratesProvider);
    }, success: 'Service price approved.');
    if (!mounted) return;
    setState(() => _saving = false);
    if (!success) ref.invalidate(_ratesProvider);
  }

  Future<void> _deleteRate(_Rate rate) async {
    final id = rate.id;
    if (_saving || id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete service?'),
        content: Text(
          'Remove "${rate.title}" from your services and prices? '
          'This only removes your service listing.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    final success = await runBookingAction(context, () async {
      final path = rate.isPending
          ? ApiEndpoints.deleteRateProposal(id)
          : ApiEndpoints.deleteRate(id);
      await ref.read(apiClientProvider).delete(path);
      ref.invalidate(_ratesProvider);
    }, success: 'Service removed from your services and prices.');
    if (!mounted) return;
    setState(() => _saving = false);
    if (!success) ref.invalidate(_ratesProvider);
  }

  Future<void> _editRate(_Rate? rate) async {
    if (_saving) return;
    final titleController = TextEditingController(text: rate?.title ?? '');
    final subtitleController = TextEditingController(
      text: rate?.subtitle ?? '',
    );
    final priceController = TextEditingController(
      text: rate == null ? '' : '${rate.price}',
    );
    var error = '';
    final result = await showDialog<_RateDraft>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.chip,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.home_repair_service_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rate == null
                                  ? 'Add your service'
                                  : 'Update service price',
                              style: AppText.h2,
                            ),
                            const SizedBox(height: 3),
                            const Text(
                              'Customers pay you directly after the work.',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (rate == null)
                    AppTextField(
                      hint: 'Service name',
                      controller: titleController,
                      icon: Icons.build_outlined,
                      maxLength: 160,
                    ),
                  if (rate == null) const SizedBox(height: 10),
                  if (rate == null)
                    AppTextField(
                      hint: 'Short description (optional)',
                      controller: subtitleController,
                      icon: Icons.notes_rounded,
                      maxLength: 255,
                    ),
                  if (rate == null) const SizedBox(height: 10),
                  AppTextField(
                    hint: 'Your price',
                    controller: priceController,
                    icon: Icons.currency_rupee_rounded,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                  if (error.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      error,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.chip,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Enter a clear price from ₹0 to ₹50,000. '
                            'Customer payment is separate from the selected plan.',
                            style: AppText.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Cancel',
                          variant: AppButtonVariant.outline,
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AppButton(
                          label: rate == null ? 'Add service' : 'Save price',
                          onPressed: () {
                            final title =
                                rate?.title ?? titleController.text.trim();
                            final subtitle =
                                rate?.subtitle ??
                                subtitleController.text.trim();
                            final price = int.tryParse(
                              priceController.text.trim(),
                            );
                            if (title.isEmpty ||
                                rate == null && title.length > 160) {
                              setDialogState(
                                () => error = 'Enter a valid service name.',
                              );
                              return;
                            }
                            if (rate == null && subtitle.length > 255) {
                              setDialogState(
                                () => error =
                                    'Keep the description under 255 characters.',
                              );
                              return;
                            }
                            if (price == null || price < 0 || price > 50000) {
                              setDialogState(
                                () =>
                                    error = 'Enter a price from ₹0 to ₹50,000.',
                              );
                              return;
                            }
                            Navigator.pop(
                              ctx,
                              _RateDraft(
                                title: title,
                                subtitle: subtitle,
                                price: price,
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    titleController.dispose();
    subtitleController.dispose();
    priceController.dispose();
    if (result == null || !mounted) return;
    setState(() => _saving = true);
    final success = await runBookingAction(
      context,
      () async {
        await ref
            .read(apiClientProvider)
            .post(
              ApiEndpoints.myRates,
              body: {
                'title': result.title,
                'subtitle': result.subtitle,
                'price': result.price,
              },
            );
        ref.invalidate(_ratesProvider);
      },
      success: rate == null
          ? 'Service added and price saved.'
          : 'Service price updated.',
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (!success) ref.invalidate(_ratesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final rates = ref.watch(_ratesProvider);
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(title: 'Services & prices', fallback: '/p/profile'),
          AsyncBody<_Rates>(
            value: rates,
            onRetry: () => ref.invalidate(_ratesProvider),
            builder: (data) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SoftCard(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.chip,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.price_change_outlined,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your services & prices',
                              style: AppText.title,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Set and update the prices customers will see.',
                              style: AppText.caption,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: 'Add service',
                  icon: Icons.add_rounded,
                  variant: AppButtonVariant.outline,
                  onPressed: _saving
                      ? null
                      : () async {
                          final added = await context.push<bool>(
                            '/p/add-service',
                          );
                          if (added == true) ref.invalidate(_ratesProvider);
                        },
                ),
                const SizedBox(height: 12),
                if (data.approved.isEmpty && data.pending.isEmpty)
                  const SoftCard(
                    child: Text(
                      'No services are configured yet. Add your first service and price.',
                      style: AppText.body,
                    ),
                  ),
                if (data.pending.isEmpty && data.approved.isNotEmpty)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                      'No pending price proposals.',
                      style: AppText.caption,
                    ),
                  ),
                for (final rate in <_Rate>[...data.approved, ...data.pending])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SoftCard(
                      padding: const EdgeInsets.all(14),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final details = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(rate.title, style: AppText.title),
                              if (rate.subtitle.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(rate.subtitle, style: AppText.caption),
                              ],
                              const SizedBox(height: 8),
                              Text(
                                rupees(rate.price),
                                style: AppText.mono(size: 18),
                              ),
                            ],
                          );
                          final actionButton = AppButton(
                            label: rate.isPending
                                ? 'Approve service price'
                                : 'Edit price',
                            icon: rate.isPending
                                ? Icons.check_rounded
                                : Icons.edit_outlined,
                            expand: false,
                            onPressed: _saving
                                ? null
                                : rate.isPending
                                ? () => _approveRate(rate)
                                : () => _editRate(rate),
                          );
                          final deleteButton = IconButton(
                            tooltip: 'Delete service',
                            visualDensity: VisualDensity.compact,
                            onPressed: _saving ? null : () => _deleteRate(rate),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                            ),
                          );
                          if (constraints.maxWidth < 420) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                details,
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(child: actionButton),
                                    deleteButton,
                                  ],
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: details),
                              const SizedBox(width: 10),
                              actionButton,
                              deleteButton,
                            ],
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
