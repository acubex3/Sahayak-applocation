import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_endpoints.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../booking/booking_widgets.dart';

class _ServiceRateDraft {
  const _ServiceRateDraft({
    required this.title,
    required this.subtitle,
    required this.price,
  });

  final String title;
  final String subtitle;
  final int price;
}

class PartnerAddServiceScreen extends ConsumerStatefulWidget {
  const PartnerAddServiceScreen({super.key});

  @override
  ConsumerState<PartnerAddServiceScreen> createState() =>
      _PartnerAddServiceScreenState();
}

class _PartnerAddServiceScreenState
    extends ConsumerState<PartnerAddServiceScreen> {
  final _detailsFormKey = GlobalKey<FormState>();
  late final TextEditingController _searchController;
  late final TextEditingController _titleController;
  late final TextEditingController _subtitleController;
  late final TextEditingController _priceController;
  final List<_ServiceRateDraft> _additionalServices = [];
  int _step = 0;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _titleController = TextEditingController();
    _subtitleController = TextEditingController();
    _priceController = TextEditingController();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _titleController.dispose();
    _subtitleController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _goBack() {
    if (_saving) return;
    if (_step > 0) {
      setState(() => _step--);
    } else {
      context.pop();
    }
  }

  void _continue() {
    if (_saving) return;
    if (_step == 0) {
      if (_titleController.text.trim().isEmpty) {
        showToast(context, 'Choose a service or enter its name.');
        return;
      }
    } else if (_step == 1) {
      if (!(_detailsFormKey.currentState?.validate() ?? false)) return;
    } else if (_step == 3) {
      _publish();
      return;
    }
    setState(() => _step++);
  }

  _ServiceRateDraft _primaryDraft() => _ServiceRateDraft(
    title: _titleController.text.trim(),
    subtitle: _subtitleController.text.trim(),
    price: int.parse(_priceController.text.trim()),
  );

  Future<void> _addAdditionalService() async {
    final titleController = TextEditingController();
    final descriptionController = TextEditingController();
    final priceController = TextEditingController();
    var error = '';

    final result = await showDialog<_ServiceRateDraft>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => Dialog(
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
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Add another service', style: AppText.h2),
                          SizedBox(height: 3),
                          Text(
                            'Add one more skill to your profile.',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AppTextField(
                  hint: 'Service name',
                  controller: titleController,
                  icon: Icons.handyman_outlined,
                  maxLength: 160,
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: 'Short description (optional)',
                  controller: descriptionController,
                  icon: Icons.notes_outlined,
                  maxLength: 255,
                ),
                const SizedBox(height: 10),
                AppTextField(
                  hint: 'Price in rupees',
                  controller: priceController,
                  icon: Icons.currency_rupee_rounded,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                if (error.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      error,
                      style: const TextStyle(
                        color: AppColors.error,
                        fontSize: 12,
                      ),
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
                          'Customers pay you directly after service. '
                          'Customer service payment details are separate from subscription plans.',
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
                        onPressed: () => Navigator.pop(dialogContext),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Add service',
                        onPressed: () {
                          final title = titleController.text.trim();
                          final price = int.tryParse(
                            priceController.text.trim(),
                          );
                          if (title.isEmpty || title.length > 160) {
                            setDialogState(
                              () => error = 'Enter a valid service name.',
                            );
                            return;
                          }
                          if (descriptionController.text.trim().length > 255) {
                            setDialogState(
                              () => error =
                                  'Keep the description under 255 characters.',
                            );
                            return;
                          }
                          if (price == null || price < 0 || price > 50000) {
                            setDialogState(
                              () => error = 'Enter a price from ₹0 to ₹50,000.',
                            );
                            return;
                          }
                          Navigator.pop(
                            dialogContext,
                            _ServiceRateDraft(
                              title: title,
                              subtitle: descriptionController.text.trim(),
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
        ),
      ),
    );

    titleController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    if (result != null && mounted) {
      setState(() => _additionalServices.add(result));
    }
  }

  Future<void> _publish() async {
    if (_saving) return;
    final services = [_primaryDraft(), ..._additionalServices];
    setState(() => _saving = true);
    final success = await runBookingAction(context, () async {
      for (final service in services) {
        await ref
            .read(apiClientProvider)
            .post(
              ApiEndpoints.myRates,
              body: {
                'title': service.title,
                'subtitle': service.subtitle,
                'price': service.price,
              },
            );
      }
    }, success: 'Services and prices published.');
    if (!mounted) return;
    setState(() => _saving = false);
    if (success) context.pop(true);
  }

  Widget _buildServicePicker(AsyncValue<List<ServiceCategory>> categories) {
    final query = _searchController.text.trim().toLowerCase();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Choose a service type', style: AppText.h2),
        const SizedBox(height: 6),
        const Text(
          'Pick a suggestion or enter your own service name below.',
          style: AppText.body,
        ),
        const SizedBox(height: 14),
        AppTextField(
          hint: 'Search service types',
          controller: _searchController,
          icon: Icons.search_rounded,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 14),
        categories.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(),
          ),
          error: (error, stack) => SoftCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Could not load service suggestions.',
                  style: AppText.body,
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ref.invalidate(categoriesProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (items) {
            final filtered = items
                .where((item) => item.name.toLowerCase().contains(query))
                .toList();
            if (filtered.isEmpty) {
              return const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No matching suggestions. You can enter a custom service name.',
                  style: AppText.caption,
                ),
              );
            }
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in filtered)
                  FilterChip(
                    avatar: Icon(item.icon, size: 16),
                    label: Text(item.name),
                    selected: _titleController.text == item.name,
                    onSelected: (_) {
                      setState(() => _titleController.text = item.name);
                    },
                    selectedColor: AppColors.successBg,
                    checkmarkColor: AppColors.primary,
                    side: const BorderSide(color: AppColors.border),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 18),
        const Text('Service name', style: AppText.label),
        const SizedBox(height: 8),
        AppTextField(
          hint: 'For example, home wiring repair',
          controller: _titleController,
          icon: Icons.edit_outlined,
          maxLength: 160,
          onChanged: (_) => setState(() {}),
        ),
      ],
    );
  }

  Widget _buildPricingForm() => Form(
    key: _detailsFormKey,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Service details & pricing', style: AppText.h2),
        const SizedBox(height: 6),
        const Text(
          'These details and the price will be shown with this service.',
          style: AppText.body,
        ),
        const SizedBox(height: 16),
        SoftCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              const Icon(Icons.handyman_outlined, color: AppColors.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_titleController.text.trim(), style: AppText.title),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppTextField(
          hint: 'Service name',
          controller: _titleController,
          icon: Icons.edit_outlined,
          maxLength: 160,
          validator: (value) {
            final title = value?.trim() ?? '';
            if (title.isEmpty) return 'Enter a service name.';
            if (title.length > 160) return 'Use 160 characters or fewer.';
            return null;
          },
        ),
        const SizedBox(height: 10),
        AppTextField(
          hint: 'Short description (optional)',
          controller: _subtitleController,
          icon: Icons.notes_outlined,
          maxLength: 255,
          validator: (value) => (value?.trim().length ?? 0) > 255
              ? 'Use 255 characters or fewer.'
              : null,
        ),
        const SizedBox(height: 10),
        AppTextField(
          hint: 'Price in rupees',
          controller: _priceController,
          icon: Icons.currency_rupee_rounded,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          validator: (value) {
            final price = int.tryParse(value?.trim() ?? '');
            if (price == null || price < 0 || price > 50000) {
              return 'Enter a price from ₹0 to ₹50,000.';
            }
            return null;
          },
        ),
        const SizedBox(height: 8),
        const Text(
          'The backend accepts service prices from ₹0 to ₹50,000.',
          style: AppText.caption,
        ),
      ],
    ),
  );

  Widget _buildAdditionalServices() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Additional service options', style: AppText.h2),
      const SizedBox(height: 6),
      const Text(
        'Add more separately priced services if you offer them. You can also skip this step.',
        style: AppText.body,
      ),
      const SizedBox(height: 14),
      if (_additionalServices.isEmpty)
        const SoftCard(
          child: Row(
            children: [
              Icon(Icons.add_circle_outline, color: AppColors.primary),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'No additional services added yet.',
                  style: AppText.body,
                ),
              ),
            ],
          ),
        ),
      for (var index = 0; index < _additionalServices.length; index++)
        Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: SoftCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _additionalServices[index].title,
                        style: AppText.title,
                      ),
                      if (_additionalServices[index].subtitle.isNotEmpty)
                        Text(
                          _additionalServices[index].subtitle,
                          style: AppText.caption,
                        ),
                    ],
                  ),
                ),
                Text(
                  rupees(_additionalServices[index].price),
                  style: AppText.mono(size: 14),
                ),
                IconButton(
                  tooltip: 'Remove service',
                  onPressed: () =>
                      setState(() => _additionalServices.removeAt(index)),
                  icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 6),
      AppButton(
        label: 'Add another service',
        icon: Icons.add_rounded,
        variant: AppButtonVariant.outline,
        onPressed: _saving ? null : _addAdditionalService,
      ),
    ],
  );

  Widget _buildReview() {
    final primary = _primaryDraft();
    final services = [primary, ..._additionalServices];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Review & publish', style: AppText.h2),
        const SizedBox(height: 6),
        const Text(
          'Check each service and price before publishing to your partner profile.',
          style: AppText.body,
        ),
        const SizedBox(height: 14),
        for (final service in services)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: SoftCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.handyman_outlined, color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(service.title, style: AppText.title),
                        if (service.subtitle.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(service.subtitle, style: AppText.caption),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(rupees(service.price), style: AppText.mono(size: 15)),
                ],
              ),
            ),
          ),
        const SoftCard(
          color: Color(0xFFF0F7F2),
          borderColor: Color(0xFFD8E9DB),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, color: AppColors.primary, size: 19),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Publishing saves these prices to your listing immediately. You can edit or remove them later.',
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stepContent(AsyncValue<List<ServiceCategory>> categories) =>
      switch (_step) {
        0 => _buildServicePicker(categories),
        1 => _buildPricingForm(),
        2 => _buildAdditionalServices(),
        _ => _buildReview(),
      };

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider);
    final stepTitle = switch (_step) {
      0 => 'Select service',
      1 => 'Service details',
      2 => 'Additional options',
      _ => 'Review & publish',
    };

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const PageHeader(
                      title: 'Add a service',
                      fallback: '/p/services-rates',
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          'STEP ${_step + 1} OF 4',
                          style: AppText.caption.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Text(stepTitle, style: AppText.caption),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (_step + 1) / 4,
                        minHeight: 6,
                        backgroundColor: AppColors.panel,
                        valueColor: const AlwaysStoppedAnimation(
                          AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    _stepContent(categories),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: AppButton(
                  label: _step == 0 ? 'Cancel' : 'Back',
                  variant: AppButtonVariant.outline,
                  onPressed: _saving ? null : _goBack,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: AppButton(
                  label: _step == 3 ? 'Save & publish' : 'Continue',
                  icon: _step == 3 ? Icons.publish_outlined : null,
                  isLoading: _saving,
                  onPressed: _saving ? null : _continue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
