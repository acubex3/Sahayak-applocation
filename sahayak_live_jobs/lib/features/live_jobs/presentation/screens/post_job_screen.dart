import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import '../../domain/live_jobs_models.dart';
import '../providers/live_jobs_providers.dart';
import '../theme/live_jobs_theme.dart';
import '../widgets/live_jobs_widgets.dart';

class PostJobScreen extends ConsumerStatefulWidget {
  const PostJobScreen({super.key});

  @override
  ConsumerState<PostJobScreen> createState() => _PostJobScreenState();
}

class _PostJobScreenState extends ConsumerState<PostJobScreen> {
  int _stepIndex = 0;

  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _rateController = TextEditingController();
  final _areaController = TextEditingController();
  final _cityController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _pincodeController = TextEditingController();

  String? _categoryId;
  int _workersNeeded = 1;
  int _durationDays = 1;
  String? _expiryLabel;
  String _experience = 'No prior experience required';
  String? _workingHours;
  DateTime? _startDate;
  DateTime? _expiresAt;
  bool _useSavedLocation = false;
  bool _isSubmitting = false;
  bool _isGettingLocation = false;
  bool _isResolvingPincode = false;
  LiveJobsViewerLocation? _selectedLocation;

  static const _stepLabels = [
    '1. Work',
    '2. Workers',
    '3. Payment',
    '4. Location',
    '5. Preview',
  ];

  static const _workingHourOptions = [
    '9 AM – 5 PM (1h break)',
    '8 AM – 6 PM (1h break)',
    '7 AM – 4 PM (1h break)',
  ];

  static const _durationPresets = [1, 2, 3, 5, 7, 10, 14, 21, 30, 45, 60, 90];
  static const _expiryOptions = <(String, Duration)>[
    ('30 minutes', Duration(minutes: 30)),
    ('1 hour', Duration(hours: 1)),
    ('2 hours', Duration(hours: 2)),
    ('4 hours', Duration(hours: 4)),
    ('6 hours', Duration(hours: 6)),
    ('8 hours', Duration(hours: 8)),
    ('12 hours', Duration(hours: 12)),
    ('24 hours', Duration(hours: 24)),
    ('2 days', Duration(days: 2)),
    ('3 days', Duration(days: 3)),
    ('7 days', Duration(days: 7)),
    ('14 days', Duration(days: 14)),
    ('30 days', Duration(days: 30)),
    ('90 days', Duration(days: 90)),
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _rateController.dispose();
    _areaController.dispose();
    _cityController.dispose();
    _landmarkController.dispose();
    _pincodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final postingAccess = ref.watch(liveJobPostingAccessProvider);
    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top App Bar
              Row(
                children: [
                  LiveJobsCircleIconButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => context.pop(),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Post Work Job',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: LiveJobsColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Find the right people for your work.',
                          style: TextStyle(
                            fontSize: 12,
                            color: LiveJobsColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  postingAccess.when(
                    data: (config) => LiveJobsStatusPill.green(
                      config.promotionalAccessActive
                          ? 'PROMOTIONAL ACCESS'
                          : config.freeEnabled
                              ? '100% FREE'
                              : config.subscriptionRequired
                                  ? 'SUBSCRIPTION REQUIRED'
                                  : config.liveJobPrice != null &&
                                          config.liveJobPrice! > 0
                                      ? '₹${config.liveJobPrice} POSTING FEE'
                                      : 'POSTING DISABLED',
                    ),
                    loading: () =>
                        LiveJobsStatusPill.neutral('CHECKING ACCESS'),
                    error: (_, __) =>
                        LiveJobsStatusPill.neutral('ACCESS UNAVAILABLE'),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              postingAccess.when(
                data: (config) => LiveJobsInfoBanner(
                  icon: config.freeEnabled || config.promotionalAccessActive
                      ? Icons.check_circle_outline_rounded
                      : Icons.info_outline_rounded,
                  highlightGreen:
                      config.freeEnabled || config.promotionalAccessActive,
                  message: config.promotionalAccessActive
                      ? 'Promotional access is active for Live Job posting.'
                      : config.freeEnabled
                          ? 'Post jobs and find workers completely FREE. No posting or hiring fees.'
                          : config.subscriptionRequired
                              ? 'An active Sahayak subscription is required to publish a Live Job.'
                              : config.liveJobPrice != null &&
                                      config.liveJobPrice! > 0
                                  ? 'A posting fee of ₹${config.liveJobPrice} applies. Secure posting payment is not available yet.'
                                  : 'Live Job posting is currently unavailable.',
                ),
                loading: () => const LinearProgressIndicator(),
                error: (_, __) => Column(
                  children: [
                    const LiveJobsInfoBanner(
                      icon: Icons.error_outline_rounded,
                      highlightGreen: false,
                      message:
                          'Could not load Live Job access settings. Please retry before publishing.',
                    ),
                    TextButton(
                      onPressed: () =>
                          ref.invalidate(liveJobPostingAccessProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // 5-Step Horizontal Pill Stepper
              LiveJobsFilterChipRow(
                labels: _stepLabels,
                selectedIndex: _stepIndex,
                onSelected: (idx) => setState(() => _stepIndex = idx),
              ),
              const SizedBox(height: 14),

              // Step Content Card
              LiveJobsCard(
                child: _buildStepBody(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepBody() {
    return switch (_stepIndex) {
      0 => _buildStep1Work(),
      1 => _buildStep2Workers(),
      2 => _buildStep3Payment(),
      3 => _buildStep4Location(),
      _ => _buildStep5Preview(),
    };
  }

  Widget _buildStep1Work() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 1 • Work Information',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        const Text('Work Job Title',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _titleController,
          decoration: _inputDecoration('Enter work job title'),
        ),
        const SizedBox(height: 14),
        const Text('Work Category',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        ref.watch(liveJobsCategoriesProvider).when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: LiveJobsLoadingState(),
              ),
              error: (error, _) => LiveJobsErrorState(
                error: error,
                onRetry: () => ref.invalidate(liveJobsCategoriesProvider),
              ),
              data: (categories) => DropdownButtonFormField<String>(
                initialValue: categories.any((item) => item.id == _categoryId)
                    ? _categoryId
                    : null,
                decoration: _inputDecoration('Select category'),
                items: categories
                    .map((item) => DropdownMenuItem(
                          value: item.id,
                          child: Text(item.name),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _categoryId = value),
              ),
            ),
        const SizedBox(height: 14),
        const Text('Work Description',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _descController,
          maxLines: 3,
          decoration: _inputDecoration('Describe the work responsibilities'),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: LiveJobsPrimaryButton(
            label: 'Continue to Workers',
            onPressed: () {
              if (_titleController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Please enter a work job title.')),
                );
                return;
              }
              if (_categoryId == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Please select a work category.')),
                );
                return;
              }
              if (_descController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please describe the work.')),
                );
                return;
              }
              setState(() => _stepIndex = 1);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Workers() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 2 • Worker Requirements',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text('Workers Needed',
                  style:
                      TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
            IconButton(
              onPressed: _workersNeeded > 1
                  ? () => setState(() => _workersNeeded--)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text('$_workersNeeded',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            IconButton(
              onPressed: () => setState(() => _workersNeeded++),
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Text('Experience Preference',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _experience,
          decoration: _inputDecoration('Experience'),
          items: const [
            'No prior experience required',
            '1+ year preferred',
            '2+ years experienced',
          ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
          onChanged: (v) {
            if (v != null) setState(() => _experience = v);
          },
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: LiveJobsPrimaryButton(
            label: 'Continue to Payment',
            onPressed: () => setState(() => _stepIndex = 2),
          ),
        ),
      ],
    );
  }

  Widget _buildStep3Payment() {
    final rate = int.tryParse(_rateController.text.trim()) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 3 • Payment & Duration',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        const Text('Daily Payment per Worker (₹)',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _rateController,
          keyboardType: TextInputType.number,
          onChanged: (_) => setState(() {}),
          decoration: _inputDecoration('e.g. 800'),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text('Duration (Days)',
                  style:
                      TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
            ),
            IconButton(
              onPressed: _durationDays > 1
                  ? () => setState(() => _durationDays--)
                  : null,
              icon: const Icon(Icons.remove_circle_outline),
            ),
            Text('$_durationDays',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            IconButton(
              onPressed: _durationDays < 90
                  ? () => setState(() => _durationDays++)
                  : null,
              icon: const Icon(Icons.add_circle_outline),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: _durationPresets
              .map(
                (days) => ChoiceChip(
                  label: Text('$days ${days == 1 ? 'day' : 'days'}'),
                  selected: _durationDays == days,
                  onSelected: (_) => setState(() => _durationDays = days),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 10),
        LiveJobsInfoBanner(
          icon: Icons.payments_outlined,
          message:
              'Estimated worker payout: ₹${rate * _durationDays}/worker (paid directly by you after work).',
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: LiveJobsPrimaryButton(
            label: 'Continue to Location',
            onPressed: () {
              if (rate <= 0) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Enter a valid daily payment.')),
                );
                return;
              }
              setState(() => _stepIndex = 3);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStep4Location() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 4 • Work Location & Hours',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: LiveJobsOutlinedButton(
            label: _isGettingLocation
                ? 'Getting current location…'
                : 'Use Current Location',
            onPressed: _isGettingLocation ? null : _useCurrentLocation,
          ),
        ),
        const SizedBox(height: 12),
        const Text('Area PIN Code',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _pincodeController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          onChanged: _onPincodeChanged,
          decoration: _inputDecoration(
            _isResolvingPincode ? 'Finding address…' : 'Enter 6-digit PIN code',
          ),
        ),
        const SizedBox(height: 12),
        const Text('Area / Locality',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _areaController,
          decoration: _inputDecoration('Area'),
        ),
        const SizedBox(height: 12),
        const Text('City / Town',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _cityController,
          decoration: _inputDecoration('City'),
        ),
        const SizedBox(height: 12),
        const Text('Nearby Landmark',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _landmarkController,
          decoration: _inputDecoration('Landmark'),
        ),
        const SizedBox(height: 12),
        const Text('Working Hours',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: _workingHours,
          decoration: _inputDecoration('Working Hours'),
          items: _workingHourOptions
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) {
            setState(() => _workingHours = v);
          },
        ),
        const SizedBox(height: 12),
        const Text('Start Date',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: _chooseStartDate,
          icon: const Icon(Icons.calendar_today_outlined, size: 16),
          label: Text(_startDate == null
              ? 'Choose start date'
              : _formatDate(_startDate!)),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: _useSavedLocation,
          onChanged: (value) =>
              setState(() => _useSavedLocation = value ?? false),
          title: const Text(
            'Use my saved location for an approximate map pin',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
          subtitle: const Text(
            'The map displays rounded coordinates; no exact location is shared.',
            style: TextStyle(fontSize: 11.5),
          ),
          controlAffinity: ListTileControlAffinity.leading,
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: LiveJobsPrimaryButton(
            label: 'Continue to Preview',
            onPressed: () {
              final pincode = _pincodeController.text.trim();
              if (pincode.isNotEmpty &&
                  (pincode.length != 6 ||
                      !RegExp(r'^[0-9]{6}$').hasMatch(pincode))) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Enter a valid 6-digit PIN code.'),
                  ),
                );
                return;
              }
              if (_workingHours == null || _startDate == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Choose working hours and a start date.'),
                  ),
                );
                return;
              }
              if (_areaController.text.trim().isEmpty ||
                  _cityController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Enter the work area and city.')),
                );
                return;
              }
              setState(() => _stepIndex = 4);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildStep5Preview() {
    final rate = int.tryParse(_rateController.text.trim()) ?? 0;
    final categories = ref.watch(liveJobsCategoriesProvider).valueOrNull ?? [];
    String categoryName = 'Category unavailable';
    for (final category in categories) {
      if (category.id == _categoryId) {
        categoryName = category.name;
        break;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Step 5 • Preview & Publish',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Text(
          _titleController.text.trim(),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          '$categoryName • $_experience',
          style: const TextStyle(
              fontSize: 12.5, color: LiveJobsColors.textSecondary),
        ),
        const SizedBox(height: 10),
        Text(
          _descController.text.trim(),
          style:
              const TextStyle(fontSize: 13, color: LiveJobsColors.textPrimary),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: LiveJobsMetricTile(
                label: 'Daily Rate',
                value: '₹$rate/day',
                darkHighlight: true,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: LiveJobsMetricTile(
                label: 'Workers Needed',
                value: '$_workersNeeded',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LiveJobsInfoBanner(
          icon: Icons.location_on_outlined,
          title: _cityController.text.trim(),
          message: [
            'Exact work address is shared with accepted workers.',
            '$_durationDays days',
            _workingHours ?? '',
            if (_startDate != null) _formatDate(_startDate!),
          ].where((part) => part.isNotEmpty).join(' • '),
        ),
        const SizedBox(height: 14),
        const Text(
          'How long should this job stay live?',
          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            for (final (label, duration) in _expiryOptions)
              ChoiceChip(
                label: Text(label),
                selected: _expiryLabel == label,
                onSelected: (_) => setState(() {
                  _expiryLabel = label;
                  _expiresAt = DateTime.now().add(duration);
                }),
              ),
            ChoiceChip(
              label: const Text('Custom'),
              selected: _expiryLabel == 'Custom',
              onSelected: (_) => _chooseExpiryDateTime(),
            ),
          ],
        ),
        if (_expiresAt != null) ...[
          const SizedBox(height: 4),
          Text(
            'This job will close on ${_formatDate(_expiresAt!)} at '
            '${TimeOfDay.fromDateTime(_expiresAt!).format(context)}.',
            style: const TextStyle(
              fontSize: 11.5,
              color: LiveJobsColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: LiveJobsPrimaryButton(
            label: _isSubmitting ? 'Publishing…' : 'Publish Work Job Free',
            onPressed: _isSubmitting ? null : _publishJob,
          ),
        ),
      ],
    );
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isGettingLocation = true);
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Turn on device location and try again.')),
        );
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Location permission is required to use current location.'),
          ),
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      await _fillAddressFromCoordinates(position.latitude, position.longitude);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not get current location: $error')),
      );
    } finally {
      if (mounted) setState(() => _isGettingLocation = false);
    }
  }

  Future<void> _fillAddressFromCoordinates(
      double latitude, double longitude) async {
    final places = await Geocoding().placemarkFromCoordinates(
      latitude,
      longitude,
    );
    if (places.isEmpty) throw Exception('No address found for this location');
    final place = places.first;
    if (!mounted) return;
    setState(() {
      _selectedLocation = LiveJobsViewerLocation(
        latitude: latitude,
        longitude: longitude,
        label: [
          place.locality,
          place.administrativeArea,
        ]
            .whereType<String>()
            .where((item) => item.trim().isNotEmpty)
            .join(', '),
      );
      _areaController.text = place.subLocality?.trim().isNotEmpty == true
          ? place.subLocality!.trim()
          : place.thoroughfare?.trim() ?? place.locality?.trim() ?? '';
      _cityController.text =
          place.locality?.trim() ?? place.administrativeArea?.trim() ?? '';
      _landmarkController.text =
          place.street?.trim().isNotEmpty == true ? place.street!.trim() : '';
      _pincodeController.text = place.postalCode?.trim() ?? '';
    });
  }

  Future<void> _onPincodeChanged(String value) async {
    final digits = value.trim();
    if (digits.length != 6 || !RegExp(r'^[0-9]{6}$').hasMatch(digits)) return;
    setState(() => _isResolvingPincode = true);
    try {
      final locations = await Geocoding().locationFromAddress('$digits, India');
      if (locations.isEmpty) return;
      final location = locations.first;
      await _fillAddressFromCoordinates(location.latitude, location.longitude);
    } on Exception catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Could not resolve this PIN code. Enter address manually.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isResolvingPincode = false);
    }
  }

  Future<void> _chooseStartDate() async {
    final firstDate =
        DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: _startDate ?? firstDate,
      firstDate: firstDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null && mounted) {
      setState(() => _startDate = date);
    }
  }

  Future<void> _chooseExpiryDateTime() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted || date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(now.add(const Duration(hours: 1))),
    );
    if (!mounted || time == null) return;
    final expiry = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (!expiry.isAfter(DateTime.now())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a future date and time.')),
      );
      return;
    }
    setState(() {
      _expiryLabel = 'Custom';
      _expiresAt = expiry;
    });
  }

  Future<void> _publishJob() async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final rate = int.tryParse(_rateController.text.trim());
    if (_titleController.text.trim().isEmpty ||
        _categoryId == null ||
        _descController.text.trim().isEmpty ||
        rate == null ||
        rate <= 0 ||
        _startDate == null ||
        _workingHours == null ||
        _areaController.text.trim().isEmpty ||
        _cityController.text.trim().isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
            content: Text('Complete all required job details first.')),
      );
      return;
    }

    if (_expiresAt == null || !_expiresAt!.isAfter(DateTime.now())) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Choose a future job expiry time.')),
      );
      return;
    }

    LiveJobsViewerLocation? location;
    location = _selectedLocation;
    if (location == null && _useSavedLocation) {
      try {
        location = await ref.read(liveJobsViewerLocationProvider.future);
      } on Exception catch (error) {
        if (!mounted) return;
        messenger.showSnackBar(
          SnackBar(content: Text('Saved location could not be loaded: $error')),
        );
        return;
      }
      if (location == null) {
        messenger.showSnackBar(
          const SnackBar(
            content:
                Text('Add saved coordinates to your profile to use a map pin.'),
          ),
        );
        return;
      }
    }

    setState(() => _isSubmitting = true);
    try {
      await ref.read(liveJobsActionsProvider).createJob(
            CreateLiveJobRequest(
              title: _titleController.text.trim(),
              categoryId: _categoryId!,
              description: _descController.text.trim(),
              experiencePreferred: _experience,
              dailyRateInr: rate,
              durationDays: _durationDays,
              workersNeeded: _workersNeeded,
              startDate: _startDate!,
              workingHours: _workingHours!,
              area: _areaController.text.trim(),
              city: _cityController.text.trim(),
              pincode: _pincodeController.text.trim(),
              landmarkNote: _landmarkController.text.trim(),
              latitude: location?.latitude,
              longitude: location?.longitude,
              expiresAt: _expiresAt,
            ),
          );
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Your job has been published.')),
      );
      router.go('/live-jobs/my-posted');
    } on Exception catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not publish job: $error')),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: LiveJobsColors.innerSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiveJobsDimens.innerRadius),
        borderSide: const BorderSide(color: LiveJobsColors.borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiveJobsDimens.innerRadius),
        borderSide: const BorderSide(color: LiveJobsColors.borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LiveJobsDimens.innerRadius),
        borderSide: const BorderSide(color: LiveJobsColors.primaryDarkGreen),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    );
  }
}
