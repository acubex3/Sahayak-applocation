import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../core/services/app_info_service.dart';
import '../../core/services/permission_service.dart';
import '../../core/validators/validators.dart';
import '../../data/app_data_providers.dart';
import '../../data/providers.dart';

class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen>
    with WidgetsBindingObserver {
  bool? _locationGranted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshLocationAccess();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refreshLocationAccess();
  }

  Future<void> _refreshLocationAccess() async {
    final status = await Permission.locationWhenInUse.status;
    if (mounted) setState(() => _locationGranted = status.isGranted);
  }

  Future<void> _manageLocationAccess() async {
    if (_locationGranted == true) {
      final open = await showConfirmDialog(
        context,
        title: 'Manage Location Access',
        message: 'Location access is controlled by your device settings.',
        confirmLabel: 'Open Settings',
      );
      if (open) await openAppSettings();
    } else {
      await PermissionService.ensure(context, AppPermission.location);
    }
    await _refreshLocationAccess();
  }

  Future<void> _changePassword() async {
    final formKey = GlobalKey<FormState>();
    final currentPw = TextEditingController();
    final newPw = TextEditingController();
    final confirmPw = TextEditingController();

    final values = await showDialog<(String, String)>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final strength = Validators.passwordStrength(newPw.text);
          final strengthLabel = switch (strength) {
            PasswordStrength.weak => 'Weak',
            PasswordStrength.fair => 'Fair',
            PasswordStrength.good => 'Good',
            PasswordStrength.strong => 'Strong',
          };
          final strengthColor = switch (strength) {
            PasswordStrength.weak => AppColors.error,
            PasswordStrength.fair => AppColors.accent,
            PasswordStrength.good => AppColors.info,
            PasswordStrength.strong => AppColors.success,
          };
          return Dialog(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.transparent,
            insetPadding: const EdgeInsets.all(20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Change Password', style: AppText.h2),
                    const SizedBox(height: 4),
                    const Text(
                      'Minimum 8 characters with letters and numbers.',
                      style: AppText.caption,
                    ),
                    const SizedBox(height: 12),
                    PasswordField(
                      hint: 'Current password',
                      controller: currentPw,
                      validator: (v) =>
                          Validators.required(v, 'Current password'),
                    ),
                    const SizedBox(height: 10),
                    PasswordField(
                      hint: 'New password (min 8 chars)',
                      controller: newPw,
                      onChanged: (_) => setDialogState(() {}),
                      validator: Validators.password,
                    ),
                    if (newPw.text.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Strength: $strengthLabel',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: strengthColor,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    PasswordField(
                      hint: 'Confirm new password',
                      controller: confirmPw,
                      validator: Validators.confirmPassword(() => newPw.text),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: AppButton(
                            label: 'Cancel',
                            variant: AppButtonVariant.outline,
                            onPressed: () => Navigator.pop(ctx, null),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppButton(
                            label: 'Update',
                            onPressed: () {
                              if (formKey.currentState!.validate()) {
                                Navigator.pop(ctx, (
                                  currentPw.text,
                                  newPw.text,
                                ));
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    currentPw.dispose();
    newPw.dispose();
    confirmPw.dispose();
    if (values == null || !mounted) return;
    try {
      await ref
          .read(authRepositoryProvider)
          .changePassword(currentPassword: values.$1, newPassword: values.$2);
      if (!mounted) return;
      await showSuccessDialog(
        context,
        title: 'Password Updated',
        message: 'Your password has been updated securely.',
      );
    } on AppException catch (e) {
      _showError(e.message);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editNominee() async {
    final profile = ref.read(userProfileProvider).valueOrNull;
    if (profile == null) {
      showToast(context, 'Your account details are still loading.');
      return;
    }
    final result = await showDialog<(String, String, String)>(
      context: context,
      builder: (_) => _NomineeDialog(
        initialName: profile.nomineeName ?? '',
        initialRelation: profile.nomineeRelation ?? '',
        initialMobile: profile.nomineeMobile ?? '',
      ),
    );
    if (result == null || !mounted) return;
    try {
      await ref
          .read(authRepositoryProvider)
          .updateNominee(
            name: result.$1,
            relation: result.$2,
            mobile: result.$3,
          );
      if (!mounted) return;
      ref.invalidate(userProfileProvider);
      await showSuccessDialog(
        context,
        title: 'Nominee saved',
        message: 'Your nominee has been updated.',
      );
    } on AppException catch (e) {
      _showError(e.message);
    }
  }

  Future<void> _openNominee() async {
    final profile = ref.read(userProfileProvider).valueOrNull;
    if (profile == null) {
      showToast(context, 'Your account details are still loading.');
      return;
    }
    final name = profile.nomineeName?.trim() ?? '';
    if (name.isEmpty) {
      await _editNominee();
      return;
    }
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Nominee details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: AppText.title),
            if ((profile.nomineeRelation ?? '').trim().isNotEmpty)
              Text('Relation: ${profile.nomineeRelation}'),
            if ((profile.nomineeMobile ?? '').trim().isNotEmpty)
              Text('Mobile: ${profile.nomineeMobile}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'delete'),
            child: const Text('Delete'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'edit'),
            child: const Text('Edit'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Done'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'edit') {
      await _editNominee();
    } else if (action == 'delete') {
      await _deleteNominee();
    }
  }

  Future<void> _deleteNominee() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Delete nominee?',
      message: 'This will remove the nominee from your account.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref
          .read(authRepositoryProvider)
          .updateNominee(name: '', relation: '', mobile: '');
      if (!mounted) return;
      ref.invalidate(userProfileProvider);
      await showSuccessDialog(
        context,
        title: 'Nominee removed',
        message: 'The nominee has been removed from your account.',
      );
    } on AppException catch (error) {
      _showError(error.message);
    }
  }

  Future<void> _raisePrivacyRequest() async {
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const _PrivacyRequestDialog(),
    );
    if (result == null || !mounted) return;
    try {
      await ref
          .read(authRepositoryProvider)
          .submitPrivacyRequest(type: result.$1, message: result.$2);
      if (!mounted) return;
      await showSuccessDialog(
        context,
        title: 'Request received',
        message: 'We will respond within 7 days.',
      );
    } on AppException catch (e) {
      _showError(e.message);
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (confirmed != true || !mounted) return;
    final auth = ref.read(authRepositoryProvider);
    try {
      final scheduledFor = await auth.requestAccountDeletion();
      if (!mounted) return;
      final when = scheduledFor == null
          ? 'after processing'
          : 'on ${DateTime.parse(scheduledFor).toLocal().toString().split(' ').first}';
      await showSuccessDialog(
        context,
        title: 'Deletion requested',
        message:
            'Your account will be removed $when. You have been signed out.',
      );
    } on AppException catch (e) {
      _showError(e.message);
      return;
    }
    if (!mounted) return;
    await ref.read(sessionProvider.notifier).signOut();
    if (mounted) context.go('/g/home');
  }

  Future<void> _logOut() async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Log out?',
      message: 'Are you sure you want to log out?',
      confirmLabel: 'Log out',
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    await ref.read(sessionProvider.notifier).signOut();
    if (mounted) context.go('/g/home');
  }

  @override
  Widget build(BuildContext context) {
    final nomineeProfile = ref.watch(userProfileProvider).valueOrNull;
    final nomineeName = nomineeProfile?.nomineeName?.trim() ?? '';
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(title: 'Security & Privacy'),
          const SizedBox(height: 14),
          const SectionHeader('Security'),
          MenuCard(
            children: [
              MenuRow(
                icon: Icons.lock_outline,
                title: 'Change Password',
                subtitle: 'Update your account password',
                onTap: _changePassword,
              ),
              MenuRow(
                icon: Icons.my_location,
                title: 'Location Access',
                subtitle: _locationGranted == null
                    ? 'Checking device permission'
                    : _locationGranted!
                    ? 'Allowed on this device'
                    : 'Currently off · Tap to allow access',
                trailing: _locationGranted == null
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Switch.adaptive(
                        value: _locationGranted!,
                        activeThumbColor: AppColors.primary,
                        onChanged: (_) => _manageLocationAccess(),
                      ),
                showDivider: false,
                onTap: _manageLocationAccess,
              ),
            ],
          ),
          const SectionHeader('Legal & Policies'),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: Column(
                children: [
                  MenuRow(
                    icon: Icons.policy_outlined,
                    title: 'Privacy, Terms & Policies',
                    subtitle: 'Privacy, Terms, Location, Payment & Refund',
                    showDivider: false,
                    onTap: () => context.push('/legal'),
                  ),
                ],
              ),
            ),
          ),
          const SectionHeader('Your Data Rights'),
          MenuCard(
            children: [
              MenuRow(
                icon: Icons.family_restroom_outlined,
                title: 'Nominee',
                subtitle: nomineeProfile == null
                    ? 'Loading nominee details'
                    : nomineeName.isEmpty
                    ? 'No nominee added'
                    : [
                        nomineeName,
                        if ((nomineeProfile.nomineeRelation ?? '')
                            .trim()
                            .isNotEmpty)
                          nomineeProfile.nomineeRelation!.trim(),
                      ].join(' · '),
                trailing: nomineeProfile == null
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        nomineeName.isEmpty
                            ? Icons.add
                            : Icons.visibility_outlined,
                        color: AppColors.primary,
                      ),
                onTap: _openNominee,
              ),
              MenuRow(
                icon: Icons.support_agent_outlined,
                title: 'Privacy Request or Grievance',
                subtitle:
                    'Access, correction or complaint. We reply within 7 days',
                showDivider: false,
                onTap: _raisePrivacyRequest,
              ),
            ],
          ),
          // Deliberately low-key: lives under Account Settings, not on Profile.
          const SectionHeader('Account Settings'),
          MenuCard(
            children: [
              MenuRow(
                icon: Icons.person_remove_outlined,
                title: 'Delete Account',
                subtitle: 'Request permanent removal of your account',
                showDivider: false,
                onTap: _deleteAccount,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Consumer(
            builder: (context, ref, _) {
              final v = ref.watch(appVersionProvider).valueOrNull;
              return Center(
                child: Text(
                  v?.formatted ?? 'Version 1.0.0 (Build 1)',
                  style: AppText.caption,
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          AppButton(label: 'Log Out', icon: Icons.logout, onPressed: _logOut),
        ],
      ),
    );
  }
}

class _NomineeDialog extends StatefulWidget {
  const _NomineeDialog({
    required this.initialName,
    required this.initialRelation,
    required this.initialMobile,
  });

  final String initialName;
  final String initialRelation;
  final String initialMobile;

  @override
  State<_NomineeDialog> createState() => _NomineeDialogState();
}

class _NomineeDialogState extends State<_NomineeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _relation = TextEditingController();
  final _mobile = TextEditingController();

  @override
  void initState() {
    super.initState();
    _name.text = widget.initialName;
    _relation.text = widget.initialRelation;
    _mobile.text = widget.initialMobile;
  }

  @override
  void dispose() {
    _name.dispose();
    _relation.dispose();
    _mobile.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Nominee', style: AppText.h2),
              const SizedBox(height: 4),
              const Text(
                'Add a trusted person who can exercise your data rights if you cannot.',
                style: AppText.caption,
              ),
              const SizedBox(height: 12),
              AppTextField(
                hint: 'Nominee full name',
                controller: _name,
                validator: (v) => Validators.required(v, 'Name'),
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Relation (e.g. Brother)',
                controller: _relation,
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Nominee mobile (optional)',
                controller: _mobile,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Save',
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          Navigator.pop(context, (
                            _name.text.trim(),
                            _relation.text.trim(),
                            _mobile.text.trim(),
                          ));
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyRequestDialog extends StatefulWidget {
  const _PrivacyRequestDialog();

  @override
  State<_PrivacyRequestDialog> createState() => _PrivacyRequestDialogState();
}

class _PrivacyRequestDialogState extends State<_PrivacyRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _message = TextEditingController();
  String _type = 'ACCESS';

  static const _types = <String, String>{
    'ACCESS': 'Access my data',
    'CORRECTION': 'Correct my data',
    'GRIEVANCE': 'Complaint about my data',
    'OTHER': 'Other',
  };

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Privacy Request', style: AppText.h2),
              const SizedBox(height: 4),
              const Text(
                'We reply within 7 days. You can also write to our grievance officer.',
                style: AppText.caption,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _type,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: [
                  for (final e in _types.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() => _type = v ?? _type),
              ),
              const SizedBox(height: 10),
              AppTextField(
                hint: 'Describe your request',
                controller: _message,
                maxLines: 4,
                validator: (v) => Validators.required(v, 'Message'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'Cancel',
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppButton(
                      label: 'Submit',
                      onPressed: () {
                        if (_formKey.currentState!.validate()) {
                          Navigator.pop(context, (_type, _message.text.trim()));
                        }
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _controller = TextEditingController();
  bool _understood = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _ready => _understood && _controller.text == 'DELETE';

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.error),
                SizedBox(width: 8),
                Text(
                  'Delete your account?',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'This will permanently remove your profile, saved addresses and booking history. You will lose access to active bookings. This cannot be undone.\n\nSome records may be kept where the law requires it.',
              style: AppText.body,
            ),
            const SizedBox(height: 12),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: AppColors.error,
              value: _understood,
              onChanged: (v) => setState(() => _understood = v ?? false),
              title: const Text(
                'I understand this is permanent',
                style: TextStyle(fontSize: 12),
              ),
            ),
            const SizedBox(height: 6),
            AppTextField(
              hint: 'Type DELETE to confirm',
              controller: _controller,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: 'Cancel',
                    variant: AppButtonVariant.tonal,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Opacity(
                    opacity: _ready ? 1 : 0.4,
                    child: SizedBox(
                      height: 44,
                      child: Material(
                        color: AppColors.error,
                        shape: const StadiumBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: _ready
                              ? () => Navigator.of(context).pop(true)
                              : null,
                          child: const Center(
                            child: Text(
                              'Delete',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
