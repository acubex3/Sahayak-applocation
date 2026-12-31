import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/services/media_service.dart';
import '../../app/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/async_states.dart';
import '../../core/widgets/brand_loader.dart';
import '../../core/widgets/common.dart';
import '../../data/app_data_providers.dart';
import '../../data/booking_store.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../core/network/api_endpoints.dart';
import '../payments/razorpay_checkout_sheet.dart';
import 'booking_widgets.dart';
import '../sahayak/work_gallery.dart';
import 'common_problems.dart';

/// Stage 1: customer books a Sahayak with Calendar date selection, dynamic IST
/// slot availability, and backend re-validation before confirmation.
class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({
    super.key,
    required this.sahayakId,
    this.initialRate = 0,
  });
  final String sahayakId;
  final int initialRate;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  final _formKey = GlobalKey<FormState>();
  late int _rate = widget.initialRate;
  DateTime _selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  DateTime? _selectedSlot;
  bool _submitting = false;
  bool _locating = false;
  bool _useCurrentLocation = false;
  TextEditingController? _addressController;
  TextEditingController get _address =>
      _addressController ??= TextEditingController(
        text: ref.read(userProfileProvider).valueOrNull?.address ?? '',
      );
  final _requirements = TextEditingController();
  final Set<String> _problems = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensurePlatformFee());
  }

  Future<void> _ensurePlatformFee() async {
    final charge = AppConfig.runtimeBookingPlatformChargeInr;
    if (charge == null || charge <= 0 || !mounted) return;
    final profile = ref.read(sahayakProfileProvider).valueOrNull;
    if (profile == null) return;
    final response = await ref
        .read(apiClientProvider)
        .get(ApiEndpoints.paymentPlatformFeeCredit);
    if (response['data'] == true || !mounted) return;
    final result = await showRazorpayCheckout(
      context,
      ref,
      purpose: PaymentPurpose.bookingPlatformFee,
      title: 'Booking platform charge',
      amountInr: charge,
      userName: profile.fullName,
      userEmail: profile.email,
      userPhone: profile.mobile,
      referenceLabel: 'BOOKING_PLATFORM_FEE',
    );
    if (result?.status == PaymentStatus.paid && mounted) {
      showToast(context, 'Platform charge paid. Continue booking.');
    }
  }

  /// Selected common problems plus any typed details; empty when neither is given.
  String get _requirementsText => [
    ..._problems,
    if (_requirements.text.trim().isNotEmpty) _requirements.text.trim(),
  ].join('. ');

  @override
  void dispose() {
    _addressController?.dispose();
    _requirements.dispose();
    super.dispose();
  }

  Future<void> _useLocation() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await MediaService.currentPosition(context);
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos != null) {
      final addr = await MediaService.addressFromPosition(pos);
      if (!mounted) return;
      _address.text =
          addr ??
          'Current location (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
    }
  }

  void _useSavedAddress() {
    final saved =
        ref.read(userProfileProvider).valueOrNull?.address.trim() ?? '';
    _address.text = saved;
  }

  bool _isDateSelectable(
    DateTime day,
    List<WorkingHoursDay> weekly,
    List<BlockedSlot> blocks,
  ) {
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );
    if (day.isBefore(today)) return false;
    final dayCfg = weekly.firstWhere(
      (d) => d.weekday == day.weekday,
      orElse: () => WorkingHoursDay(
        weekday: day.weekday,
        isWorking: false,
        startHour: 9,
        startMinute: 0,
        endHour: 18,
        endMinute: 0,
      ),
    );
    if (!dayCfg.isWorking) return false;
    final fullDayBlocked = blocks.any(
      (b) =>
          b.isFullDay &&
          b.date.year == day.year &&
          b.date.month == day.month &&
          b.date.day == day.day,
    );
    return !fullDayBlocked;
  }

  Future<void> _pickCalendarDate(
    List<WorkingHoursDay> weekly,
    List<BlockedSlot> blocks,
  ) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    var initial = _selectedDate;
    for (var i = 0; i < 30; i++) {
      final candidate = today.add(Duration(days: i));
      if (i == 0 && _isDateSelectable(initial, weekly, blocks)) break;
      if (_isDateSelectable(candidate, weekly, blocks)) {
        initial = candidate;
        break;
      }
    }

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 60)),
      selectableDayPredicate: (d) => _isDateSelectable(d, weekly, blocks),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _selectedSlot = null;
      });
    }
  }

  Future<void> _review(Sahayak s) async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSlot == null) {
      showToast(context, 'Please select an available time slot.');
      return;
    }

    // Re-validate slot availability against the server before review/confirm
    final availability = await ref.read(
      sahayakAvailabilityProvider(s.id).future,
    );
    if (!mounted) return;
    final bookings = ref.read(bookingStoreProvider);
    final latestSlots = computeAvailableSlots(
      date: _selectedDate,
      sahayakId: s.id,
      weeklyHours: availability.weeklyHours,
      blockedSlots: availability.blocks,
      bookings: bookings,
    );
    final stillAvailable = latestSlots.any(
      (slot) => slot.available && slot.dateTime == _selectedSlot,
    );
    if (!stillAvailable) {
      setState(() => _selectedSlot = null);
      showToast(
        context,
        'That time slot is no longer available. Please choose another.',
      );
      return;
    }

    final rate = s.rates[_rate.clamp(0, s.rates.length - 1)];
    final scheduledAt = _selectedSlot!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Review your booking'),
            leading: IconButton(
              onPressed: () => Navigator.pop(ctx, false),
              icon: const Icon(Icons.close),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              InfoRow(
                Icons.person_outline,
                'Sahayak',
                '${s.name} · ${s.title}',
              ),
              InfoRow(Icons.build_outlined, 'Service', rate.name),
              if (_requirementsText.isNotEmpty)
                InfoRow(Icons.edit_note, 'Requirements', _requirementsText),
              InfoRow(
                Icons.location_on_outlined,
                'Location',
                _address.text.trim(),
              ),
              InfoRow(
                Icons.schedule,
                'Selected Date & Time (IST)',
                formatWhen(scheduledAt),
              ),
              InfoRow(
                Icons.payments_outlined,
                'Service price',
                rupees(rate.price),
              ),
              const Text(
                'Slot availability is re-verified on the server before confirmation.',
                style: AppText.caption,
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            minimum: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Edit',
                    variant: AppButtonVariant.outline,
                    height: 46,
                    onPressed: () => Navigator.pop(ctx, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: AppButton(
                    label: 'Submit Booking',
                    height: 46,
                    onPressed: () => Navigator.pop(ctx, true),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (ok == true && mounted) await _submit(s, rate, scheduledAt);
  }

  Future<void> _submit(Sahayak s, RateItem rate, DateTime scheduledAt) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    Booking? created;
    final okay = await runBookingAction(context, () async {
      try {
        created = await ref
            .read(bookingStoreProvider.notifier)
            .create(
              sahayak: s,
              rate: rate,
              requirements: _requirementsText,
              address: _address.text,
              scheduledAt: scheduledAt,
            );
      } on BookingException {
        if (mounted) ref.invalidate(sahayakProvider(widget.sahayakId));
        rethrow;
      }
    });
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!okay || created == null) return;
    await showSuccessDialog(
      context,
      title: 'Booking requested',
      message:
          'Reference ${created!.reference} for ${formatWhen(scheduledAt)}. ${s.name} has been notified.',
      buttonLabel: 'View Booking',
    );
    if (mounted) context.go('/booking/${created!.id}');
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(sahayakProvider(widget.sahayakId));
    return Scaffold(
      body: LoadingOverlay(
        visible: _submitting,
        message: 'Booking your Sahayak...\nThis takes a few seconds',
        child: SafeArea(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: PageHeader(title: 'Book a Sahayak'),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    if (AppConfig.runtimeBookingPlatformChargeInr != null &&
                        AppConfig.runtimeBookingPlatformChargeInr! > 0)
                      SoftCard(
                        child: Text(
                          'Booking platform charge: ₹${AppConfig.runtimeBookingPlatformChargeInr}. Sahayak service fees are paid separately.',
                          style: AppText.caption,
                        ),
                      ),
                    if (AppConfig.runtimeBookingPlatformChargeInr != null &&
                        AppConfig.runtimeBookingPlatformChargeInr! > 0)
                      const SizedBox(height: 12),
                    AsyncBody<Sahayak>(
                      value: value,
                      onRetry: () =>
                          ref.invalidate(sahayakProvider(widget.sahayakId)),
                      builder: _form,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _form(Sahayak s) {
    if (s.rates.isEmpty) {
      return const EmptyState(
        icon: Icons.build_outlined,
        title: 'Booking unavailable',
        message:
            'This Sahayak has no approved service price yet. Please try again after their service price is approved.',
      );
    }
    final rate = s.rates[_rate.clamp(0, s.rates.length - 1)];
    final availabilityState = ref.watch(sahayakAvailabilityProvider(s.id));
    if (availabilityState.hasError && !availabilityState.hasValue) {
      return ErrorState(
        error: availabilityState.error!,
        onRetry: () => ref.invalidate(sahayakAvailabilityProvider(s.id)),
      );
    }
    if (!availabilityState.hasValue) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Center(child: BrandLoader(message: 'Loading availability...')),
      );
    }
    final availability = availabilityState.requireValue;
    final weekly = availability.weeklyHours;
    final blocks = availability.blocks;
    final isFullDayHoliday = blocks.any(
      (block) =>
          block.isFullDay &&
          block.date.year == _selectedDate.year &&
          block.date.month == _selectedDate.month &&
          block.date.day == _selectedDate.day,
    );
    final bookings = ref.watch(bookingStoreProvider);
    final slots = computeAvailableSlots(
      date: _selectedDate,
      sahayakId: s.id,
      weeklyHours: weekly,
      blockedSlots: blocks,
      bookings: bookings,
    );

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SoftCard(
            child: Row(
              children: [
                AvatarCircle(name: s.name, size: 46, photoPath: s.photoPath),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.name, style: AppText.title.copyWith(fontSize: 14)),
                      Text(s.title, style: AppText.caption),
                    ],
                  ),
                ),
                Text(rupees(rate.price), style: AppText.mono(size: 15)),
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
            const SectionHeader('Previous Work'),
            WorkGallery(media: s.media),
          ],
          const SectionHeader('Service'),
          for (var i = 0; i < s.rates.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SoftCard(
                radius: AppRadius.md,
                color: i == _rate ? AppColors.chip : Colors.white,
                borderColor: i == _rate ? AppColors.primary : AppColors.border,
                onTap: () => setState(() => _rate = i),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(s.rates[i].name, style: AppText.title),
                    ),
                    Text(
                      rupees(s.rates[i].price),
                      style: AppText.mono(size: 13),
                    ),
                  ],
                ),
              ),
            ),
          const SectionHeader('What do you need? (optional)'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final problem in commonProblemsFor(s.categoryId))
                FilterChip(
                  label: Text(problem, style: const TextStyle(fontSize: 12)),
                  selected: _problems.contains(problem),
                  selectedColor: AppColors.chip,
                  checkmarkColor: AppColors.primary,
                  onSelected: (on) => setState(
                    () =>
                        on ? _problems.add(problem) : _problems.remove(problem),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          AppTextField(
            hint: 'Add more details (optional)',
            icon: Icons.edit_note,
            controller: _requirements,
            maxLines: 3,
          ),
          const SectionHeader('Service location'),
          SoftCard(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: FilterChip(
                    label: const Text('Saved location'),
                    selected: !_useCurrentLocation,
                    selectedColor: AppColors.chip,
                    checkmarkColor: AppColors.primary,
                    onSelected: (_) {
                      setState(() => _useCurrentLocation = false);
                      _useSavedAddress();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilterChip(
                    label: const Text('Use current location'),
                    selected: _useCurrentLocation,
                    selectedColor: AppColors.chip,
                    checkmarkColor: AppColors.primary,
                    onSelected: (_) {
                      setState(() => _useCurrentLocation = true);
                      _useLocation();
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          AppTextField(
            hint: 'Address',
            icon: Icons.location_on_outlined,
            controller: _address,
            validator: (v) => (v == null || v.trim().length < 5)
                ? 'Enter the service address'
                : null,
            suffix: _locating
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : DetectPill(onTap: _useLocation),
          ),
          const SectionHeader('Select Date (IST)'),
          SoftCard(
            onTap: () => _pickCalendarDate(weekly, blocks),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                    style: AppText.title,
                  ),
                ),
                const Text(
                  'Change Date',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SectionHeader('Available Time Slots (IST)'),
          if (isFullDayHoliday)
            SoftCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'This Sahayak is on holiday on this date.',
                    style: AppText.title,
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Choose another available day or find another Sahayak. No booking can be made for this holiday.',
                    style: AppText.caption,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          label: 'Choose another day',
                          variant: AppButtonVariant.outline,
                          expand: true,
                          onPressed: () => _pickCalendarDate(weekly, blocks),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: AppButton(
                          label: 'Find another Sahayak',
                          variant: AppButtonVariant.tonal,
                          expand: true,
                          onPressed: () =>
                              context.go('/search/category/${s.categoryId}'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else if (slots.isEmpty)
            const SoftCard(
              child: Text(
                'Sahayak is unavailable on this date. Please choose another date from the calendar.',
                style: AppText.caption,
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final slot in slots)
                  Opacity(
                    opacity: slot.available ? 1 : 0.4,
                    child: FilterChipPill(
                      label: slot.available
                          ? formatTime(slot.dateTime)
                          : '${formatTime(slot.dateTime)} (${slot.reason})',
                      selected: _selectedSlot == slot.dateTime,
                      onTap: slot.available
                          ? () => setState(() => _selectedSlot = slot.dateTime)
                          : () {},
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 20),
          AppButton(
            label: _submitting ? 'Submitting...' : 'Review Booking',
            height: 48,
            isLoading: _submitting,
            onPressed: _submitting ? null : () => _review(s),
          ),
        ],
      ),
    );
  }
}
