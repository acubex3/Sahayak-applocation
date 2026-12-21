import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/media_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../booking/booking_widgets.dart';

/// Stage 6: the Sahayak records what was done and the bill. The backend
/// validates the amounts and then issues the completion OTP to the customer.
class CompletionFormScreen extends ConsumerStatefulWidget {
  const CompletionFormScreen({super.key, required this.bookingId});
  final String bookingId;

  @override
  ConsumerState<CompletionFormScreen> createState() =>
      _CompletionFormScreenState();
}

class _CompletionFormScreenState extends ConsumerState<CompletionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _work = TextEditingController();
  final _extraWork = TextEditingController();
  final _service = TextEditingController();
  final _extraCharges = TextEditingController();
  final List<LineItem> _materials = [];
  final List<String> _photos = [];
  bool _submitting = false;
  bool _seeded = false;

  @override
  void dispose() {
    _work.dispose();
    _extraWork.dispose();
    _service.dispose();
    _extraCharges.dispose();
    super.dispose();
  }

  int _int(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  int get _total =>
      _int(_service) +
      _materials.fold<int>(0, (a, m) => a + m.amount) +
      _int(_extraCharges);

  Future<void> _addMaterial() async {
    final name = TextEditingController();
    final amount = TextEditingController();
    final item = await showDialog<LineItem>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        title: const Text('Add material / part'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(hint: 'Item name', controller: name),
            const SizedBox(height: 10),
            AppTextField(
              hint: 'Amount (₹)',
              controller: amount,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              final a = int.tryParse(amount.text.trim()) ?? 0;
              if (name.text.trim().isEmpty || a <= 0) return;
              Navigator.pop(ctx, LineItem(name.text.trim(), a));
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (item != null && mounted) setState(() => _materials.add(item));
  }

  Future<void> _addPhoto() async {
    if (_photos.length >= 3) {
      showToast(context, 'You can add up to 3 photos.');
      return;
    }
    final choice = await showImageSourceSheet(context, title: 'Add work photo');
    if (choice == null || choice == ImageChoice.remove || !mounted) return;
    final file = await MediaService.pickImage(
      context,
      choice == ImageChoice.camera ? ImageSource.camera : ImageSource.gallery,
    );
    if (file != null && mounted) setState(() => _photos.add(file.path));
  }

  Future<void> _submit() async {
    if (_submitting) return; // prevents duplicate completion submissions
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    final ok = await runBookingAction(
      context,
      () => ref.read(bookingStoreProvider.notifier).submitCompletion(
            widget.bookingId,
            CompletionDetails(
              workDescription: _work.text.trim(),
              serviceAmount: _int(_service),
              materials: List.of(_materials),
              additionalWork: _extraWork.text.trim(),
              additionalCharges: _int(_extraCharges),
              photoPaths: List.of(_photos),
              submittedAt: DateTime.now(),
            ),
          ),
      success:
          'Submitted. The customer will review the bill and share the OTP.',
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final b = ref.watch(bookingByIdProvider(widget.bookingId));
    if (b == null) {
      return const Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              children: [
                PageHeader(title: 'Complete work', fallback: '/p/jobs'),
                EmptyState(icon: Icons.search_off, title: 'Booking not found'),
              ],
            ),
          ),
        ),
      );
    }
    if (!_seeded) {
      _service.text = b.baseAmount.toString();
      _seeded = true;
    }
    final numberFormatters = [FilteringTextInputFormatter.digitsOnly];

    return Scaffold(
      body: ScrollPage(
        children: [
          PageHeader(
            title: 'Complete work',
            subtitle: '${b.reference} · ${b.service}',
            fallback: '/p/jobs',
          ),
          const SizedBox(height: 14),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Work performed', style: AppText.h2),
                const SizedBox(height: 8),
                AppTextField(
                  hint: 'Describe the work you completed',
                  icon: Icons.build_outlined,
                  controller: _work,
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().length < 10)
                      ? 'Describe the work (at least 10 characters)'
                      : null,
                ),
                const SizedBox(height: 10),
                if (!b.priceAgreementEnabled)
                  AppTextField(
                    hint: 'Additional work (optional)',
                    icon: Icons.add_task,
                    controller: _extraWork,
                    maxLines: 2,
                  ),
                const SectionHeader('Charges'),
                AppTextField(
                  hint: 'Service amount (₹)',
                  icon: Icons.payments_outlined,
                  controller: _service,
                  readOnly: b.priceAgreementEnabled,
                  keyboardType: TextInputType.number,
                  inputFormatters: numberFormatters,
                  onChanged: (_) => setState(() {}),
                  validator: (v) {
                    final value = int.tryParse(v ?? '');
                    if (value == null ||
                        value < 0 ||
                        (!b.priceAgreementEnabled && value == 0)) {
                      return 'Enter the service amount';
                    }
                    return null;
                  },
                ),
                if (!b.priceAgreementEnabled) ...[
                  const SizedBox(height: 10),
                  AppTextField(
                    hint: 'Additional charges (₹, optional)',
                    icon: Icons.add_circle_outline,
                    controller: _extraCharges,
                    keyboardType: TextInputType.number,
                    inputFormatters: numberFormatters,
                    onChanged: (_) => setState(() {}),
                  ),
                ],
                const SectionHeader('Materials / parts used'),
                for (var i = 0; i < _materials.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SoftCard(
                      radius: AppRadius.md,
                      padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _materials[i].name,
                              style: AppText.title,
                            ),
                          ),
                          Text(
                            rupees(_materials[i].amount),
                            style: AppText.mono(size: 13),
                          ),
                          IconButton(
                            tooltip: 'Remove',
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () =>
                                setState(() => _materials.removeAt(i)),
                          ),
                        ],
                      ),
                    ),
                  ),
                AppButton(
                  label: 'Add material',
                  icon: Icons.add,
                  variant: AppButtonVariant.outline,
                  onPressed: _addMaterial,
                ),
                const SectionHeader('Supporting photos (optional)'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < _photos.length; i++)
                      Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.file(
                              File(_photos[i]),
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: GestureDetector(
                              onTap: () => setState(() => _photos.removeAt(i)),
                              child: Container(
                                decoration: const BoxDecoration(
                                  color: Colors.black54,
                                  shape: BoxShape.circle,
                                ),
                                padding: const EdgeInsets.all(2),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (_photos.length < 3)
                      GestureDetector(
                        onTap: _addPhoto,
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.chip,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.add_a_photo_outlined,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SectionHeader('Bill preview'),
                SoftCard(
                  child: Column(
                    children: [
                      _row('Service charge', _int(_service)),
                      for (final m in _materials) _row(m.name, m.amount),
                      if (_int(_extraCharges) > 0)
                        _row('Additional charges', _int(_extraCharges)),
                      const Divider(height: 16, color: AppColors.border),
                      _row('Total', _total, bold: true),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'The customer reviews this bill before sharing the completion OTP. Amounts are validated by the server and cannot be changed after submission.',
                  style: AppText.caption,
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: _submitting ? 'Submitting...' : 'Submit completion',
                  height: 48,
                  onPressed: _submitting ? null : _submit,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, int amount, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: bold ? AppText.title : AppText.body),
            ),
            Text(rupees(amount), style: AppText.mono(size: bold ? 15 : 12.5)),
          ],
        ),
      );
}
