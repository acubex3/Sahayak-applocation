import 'dart:io';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/services/media_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';
import '../../data/providers.dart';
import '../../data/signup.dart';
import 'signup_widgets.dart';

void showPolicySheet(BuildContext context, String title) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (_, controller) => ListView(
        controller: controller,
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          const Text(
            'Placeholder text. The final legal copy will be shown here once it is ready and loaded from the backend.',
            style: AppText.body,
          ),
        ],
      ),
    ),
  );
}

class ProfessionalStepScreen extends ConsumerStatefulWidget {
  const ProfessionalStepScreen({super.key});

  @override
  ConsumerState<ProfessionalStepScreen> createState() =>
      _ProfessionalStepScreenState();
}

class _ProfessionalStepScreenState
    extends ConsumerState<ProfessionalStepScreen> {
  final _formKey = GlobalKey<FormState>();
  String? _categoryId;
  late final TextEditingController _shop;
  late final TextEditingController _address;
  late final TextEditingController _location;
  double? _lat;
  double? _lng;
  String? _idPath;
  String? _idName;
  int? _idSize;
  bool _terms = false; // never pre-checked
  bool _idError = false;
  bool _termsError = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    final d = ref.read(partnerSignupProvider);
    _categoryId = d.categoryId.isEmpty ? null : d.categoryId;
    _shop = TextEditingController(text: d.shopName);
    _address = TextEditingController(text: d.businessAddress);
    _location = TextEditingController(text: d.locationLabel);
    _lat = d.latitude;
    _lng = d.longitude;
    _idPath = d.idProofPath;
    _idName = d.idProofName;
    _idSize = d.idProofSize;
    _terms = d.termsAccepted;
  }

  @override
  void dispose() {
    _shop.dispose();
    _address.dispose();
    _location.dispose();
    super.dispose();
  }

  void _save() => ref
      .read(partnerSignupProvider.notifier)
      .update(
        (d) => d.copyWith(
          categoryId: _categoryId ?? '',
          shopName: _shop.text.trim(),
          businessAddress: _address.text.trim(),
          locationLabel: _location.text.trim(),
          latitude: _lat,
          longitude: _lng,
          idProofPath: _idPath,
          idProofName: _idName,
          idProofSize: _idSize,
          clearIdProof: _idPath == null,
          termsAccepted: _terms,
        ),
      );

  Future<void> _detect() async {
    if (_locating) return;
    setState(() => _locating = true);
    final pos = await MediaService.currentPosition(context);
    if (!mounted) return;
    setState(() => _locating = false);
    if (pos != null) {
      final addr = await MediaService.addressFromPosition(pos);
      if (!mounted) return;
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
        _location.text =
            addr ??
            'Current location (${pos.latitude.toStringAsFixed(4)}, ${pos.longitude.toStringAsFixed(4)})';
      });
    }
  }

  Future<void> _pickDocument() async {
    final doc = await MediaService.pickDocument(context);
    if (doc != null && mounted) {
      setState(() {
        _idPath = doc.path;
        _idName = doc.name;
        _idSize = doc.sizeBytes;
        _idError = false;
      });
    }
  }

  Future<void> _captureDocument() async {
    final file = await MediaService.pickImage(context, ImageSource.camera);
    if (file == null || !mounted) return;
    final size = await File(file.path).length();
    if (size > MediaService.maxDocumentBytes) {
      if (mounted) showToast(context, 'Photo is larger than 5 MB. Try again.');
      return;
    }
    setState(() {
      _idPath = file.path;
      _idName = file.name;
      _idSize = size;
      _idError = false;
    });
  }

  bool get _idIsImage {
    final n = (_idName ?? '').toLowerCase();
    return n.endsWith('.jpg') || n.endsWith('.jpeg') || n.endsWith('.png');
  }

  void _next() {
    final valid = _formKey.currentState!.validate();
    setState(() {
      _idError = _idPath == null;
      _termsError = !_terms;
    });
    if (!valid || _idPath == null || !_terms) return;
    _save();
    context.push('/partner-signup/password');
  }

  @override
  Widget build(BuildContext context) {
    return SignupScaffold(
      step: 2,
      title: 'Professional Details',
      subtitle: 'Add your business details and ID so customers can book you.',
      children: [
        Form(
          key: _formKey,
          child: Column(
            children: [
              ref
                  .watch(categoriesProvider)
                  .when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: LinearProgressIndicator(),
                    ),
                    error: (err, stack) => const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Text(
                        'Could not load services. Check your connection and reopen this screen.',
                        style: TextStyle(fontSize: 11, color: AppColors.error),
                      ),
                    ),
                    data: (categories) => DropdownButtonFormField<String>(
                      initialValue: categories.any((c) => c.id == _categoryId)
                          ? _categoryId
                          : null,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        hintText: 'Service you offer',
                        prefixIcon: Icon(Icons.handyman_outlined),
                      ),
                      items: [
                        for (final c in categories)
                          DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ],
                      validator: (v) =>
                          v == null ? 'Choose the service you offer' : null,
                      onChanged: (v) => setState(() => _categoryId = v),
                    ),
                  ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Shop name / company name (optional)',
                icon: Icons.storefront_outlined,
                controller: _shop,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Business address (optional)',
                icon: Icons.business_outlined,
                controller: _address,
                maxLines: 3,
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Current location (detect or type)',
                icon: Icons.location_on_outlined,
                controller: _location,
                validator: (v) => Validators.required(v, 'Current location'),
                suffix: _locating
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : DetectPill(onTap: _detect),
              ),
            ],
          ),
        ),
        const SectionHeader('ID proof'),
        SoftCard(
          borderColor: _idError ? AppColors.error : AppColors.border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_idPath == null) ...[
                const Text(
                  'Upload a government ID (PDF, JPG or PNG, up to 5 MB).',
                  style: AppText.body,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Your document is stored securely and is never shown publicly.',
                  style: AppText.caption,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: AppButton(
                        label: 'Upload file',
                        icon: Icons.upload_file,
                        variant: AppButtonVariant.outline,
                        onPressed: _pickDocument,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppButton(
                        label: 'Use camera',
                        icon: Icons.photo_camera_outlined,
                        variant: AppButtonVariant.outline,
                        onPressed: _captureDocument,
                      ),
                    ),
                  ],
                ),
                if (_idError)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'ID proof is required',
                      style: TextStyle(fontSize: 11, color: AppColors.error),
                    ),
                  ),
              ] else
                Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppColors.chip,
                        borderRadius: BorderRadius.circular(12),
                        image: _idIsImage
                            ? DecorationImage(
                                image: FileImage(File(_idPath!)),
                                fit: BoxFit.cover,
                              )
                            : null,
                      ),
                      child: _idIsImage
                          ? null
                          : const Icon(
                              Icons.picture_as_pdf_outlined,
                              color: AppColors.primary,
                            ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _idName ?? 'Document',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.title,
                          ),
                          Text(
                            _idSize == null
                                ? ''
                                : '${(_idSize! / 1024).round()} KB · ready to upload',
                            style: AppText.caption,
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove document',
                      icon: const Icon(Icons.close, size: 18),
                      onPressed: () => setState(() {
                        _idPath = null;
                        _idName = null;
                        _idSize = null;
                      }),
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Semantics(
          label: 'Accept Terms and Conditions and Privacy Policy',
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Checkbox(
                value: _terms,
                activeColor: AppColors.primary,
                onChanged: (v) => setState(() {
                  _terms = v ?? false;
                  _termsError = false;
                }),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text.rich(
                    TextSpan(
                      style: const TextStyle(fontSize: 11.5, height: 1.4),
                      children: [
                        const TextSpan(text: 'I accept the '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: GestureDetector(
                            onTap: () =>
                                showPolicySheet(context, 'Terms & Conditions'),
                            child: const Text(
                              'Terms and Conditions',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                        const TextSpan(text: ' and '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.baseline,
                          baseline: TextBaseline.alphabetic,
                          child: GestureDetector(
                            onTap: () =>
                                showPolicySheet(context, 'Privacy Policy'),
                            child: const Text(
                              'Privacy Policy',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_termsError)
          const Padding(
            padding: EdgeInsets.only(left: 12, bottom: 4),
            child: Text(
              'Please accept the Terms to continue',
              style: TextStyle(fontSize: 11, color: AppColors.error),
            ),
          ),
        const SizedBox(height: 14),
        StepButtons(
          onBack: () {
            _save();
            context.pop();
          },
          onContinue: _next,
        ),
      ],
    );
  }
}
