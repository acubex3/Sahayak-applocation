import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  final _customCategoryController = TextEditingController();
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
    _customCategoryController.dispose();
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
                    onTap: () => popOrGoToLiveJobsDashboard(context),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Post Work',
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
                  LiveJobsStatusPill.neutral('POSTING ACCESS'),
                ],
              ),
              const SizedBox(height: 14),

              const LiveJobsInfoBanner(
                icon: Icons.info_outline_rounded,
                highlightGreen: false,
                message:
                    'Posting requires an active Live Work posting plan or Admin-granted free access.',
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () =>
                      context.push('/live-jobs/subscriptions?scope=POST'),
                  icon: const Icon(Icons.workspace_premium_outlined),
                  label: const Text('View posting plans'),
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
        const Text('Work Title',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: _titleController,
          decoration: _inputDecoration('Enter work title'),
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
              data: _buildCategoryChoices,
            ),
        if (_categoryId == 'other') ...[
          const SizedBox(height: 12),
          TextField(
            controller: _customCategoryController,
            maxLength: 50,
            maxLengthEnforcement: MaxLengthEnforcement.enforced,
            decoration: _inputDecoration('Enter Work Category (Optional)'),
          ),
        ],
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
                  const SnackBar(content: Text('Please enter a work title.')),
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
              if (!_validateCustomCategory()) return;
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
          isExpanded: true,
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
    final categoryName = _selectedCategoryLabel(categories);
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
          'How long should this work stay available?',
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
            'This work will close on ${_formatDate(_expiresAt!)} at '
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
            label: _isSubmitting ? 'Publishing…' : 'Publish Live Work',
            onPressed: _isSubmitting ? null : _publishJob,
            isLoading: _isSubmitting,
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
    final expiry =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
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
            content: Text('Complete all required work details first.')),
      );
      return;
    }
    if (!_validateCustomCategory()) return;

    if (_expiresAt == null || !_expiresAt!.isAfter(DateTime.now())) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Choose a future work expiry time.')),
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
              customCategory: _normalizedCustomCategory(),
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
        const SnackBar(content: Text('Your work has been posted.')),
      );
      router.pushReplacement('/live-jobs/post/success');
    } on Exception catch (error) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(content: Text('Could not publish work: $error')),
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

  Widget _buildCategoryChoices(List<LiveJobCategory> categories) {
    final options = [
      ...categories.where((category) => category.id != 'other'),
      ...categories.where((category) => category.id == 'other'),
    ];
    if (options.isEmpty) {
      return const Text('No work categories are available right now.');
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 8.0;
        final columns = constraints.maxWidth >= 540 ? 3 : 2;
        final cardWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: options.map((category) {
            final selected = _categoryId == category.id;
            final label = category.id == 'other' ? 'Other' : category.name;
            return SizedBox(
              width: cardWidth,
              child: Semantics(
                button: true,
                selected: selected,
                label: '$label work category',
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => setState(() => _categoryId = category.id),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 12),
                    decoration: BoxDecoration(
                      color: selected
                          ? const Color(0xFFE8F3EA)
                          : LiveJobsColors.cardWhite,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected
                            ? LiveJobsColors.primaryDarkGreen
                            : LiveJobsColors.borderLight,
                        width: selected ? 1.5 : 1,
                      ),
                      boxShadow: selected
                          ? const [
                              BoxShadow(
                                color: Color(0x140B4619),
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ]
                          : const [],
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _categoryIcon(category.id),
                          size: 20,
                          color: selected
                              ? LiveJobsColors.primaryDarkGreen
                              : LiveJobsColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: LiveJobsColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  IconData _categoryIcon(String id) => switch (id) {
        'electrician' => Icons.electrical_services_rounded,
        'plumber' => Icons.plumbing_rounded,
        'carpenter' => Icons.handyman_rounded,
        'painter' => Icons.format_paint_rounded,
        'cleaning' || 'cleaning-maintenance' => Icons.cleaning_services_rounded,
        'ac-repair' => Icons.ac_unit_rounded,
        'appliance-repair' => Icons.kitchen_rounded,
        'driver' => Icons.local_taxi_rounded,
        'tutor' => Icons.menu_book_rounded,
        'home-shifting' => Icons.local_shipping_rounded,
        'gardening' || 'agriculture-farm' => Icons.yard_rounded,
        'beautician' => Icons.face_retouching_natural_rounded,
        'photographer' => Icons.photo_camera_rounded,
        'event-helper' || 'event-management' => Icons.celebration_rounded,
        'delivery' => Icons.delivery_dining_rounded,
        'computer-repair' => Icons.computer_rounded,
        'mobile-repair' => Icons.phone_android_rounded,
        'warehouse-loading' ||
        'construction-labour' =>
          Icons.construction_rounded,
        'other' => Icons.work_outline_rounded,
        _ => Icons.handyman_rounded,
      };

  String _selectedCategoryLabel(List<LiveJobCategory> categories) {
    final customCategory = _normalizedCustomCategory();
    if (customCategory != null) return customCategory;
    for (final category in categories) {
      if (category.id == _categoryId) {
        return category.id == 'other' ? 'Other' : category.name;
      }
    }
    return 'Category unavailable';
  }

  String? _normalizedCustomCategory() {
    if (_categoryId != 'other') return null;
    final value = _customCategoryController.text.trim();
    return value.isEmpty ? null : value;
  }

  bool _validateCustomCategory() {
    final value = _normalizedCustomCategory();
    if (value == null) return true;
    if (value.length > 50) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Use 50 characters or fewer.')),
      );
      return false;
    }
    if (!RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(value)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter at least one letter or number.'),
        ),
      );
      return false;
    }
    return true;
  }
}

class PostWorkSuccessScreen extends StatelessWidget {
  const PostWorkSuccessScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LiveJobsColors.scaffoldBg,
      appBar: AppBar(
        title: const Text('Work Posted'),
        leading: IconButton(
          tooltip: 'Back to Live Work',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  size: 72,
                  color: LiveJobsColors.primaryDarkGreen,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Your Live Work is posted',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: LiveJobsColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Nearby Sahayaks can now view and respond to your work request.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: LiveJobsColors.textSecondary,
                    fontSize: 14,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: LiveJobsPrimaryButton(
                    label: 'Back to Live Work',
                    onPressed: () => context.pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
