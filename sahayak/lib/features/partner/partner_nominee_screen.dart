import 'package:flutter/material.dart' hide Text;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/errors/app_exceptions.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class PartnerNomineeScreen extends ConsumerWidget {
  const PartnerNomineeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    if (profile.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (profile.hasError) {
      return Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () => ref.invalidate(userProfileProvider),
            child: const Text('Could not load nominee details. Retry'),
          ),
        ),
      );
    }
    return _NomineeForm(
      key: ValueKey(profile.requireValue.id),
      profile: profile.requireValue,
    );
  }
}

class _NomineeForm extends ConsumerStatefulWidget {
  const _NomineeForm({super.key, required this.profile});

  final UserProfileData profile;

  @override
  ConsumerState<_NomineeForm> createState() => _NomineeFormState();
}

class _NomineeFormState extends ConsumerState<_NomineeForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _relation;
  late final TextEditingController _mobile;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.profile.nomineeName ?? '');
    _relation =
        TextEditingController(text: widget.profile.nomineeRelation ?? '');
    _mobile = TextEditingController(text: widget.profile.nomineeMobile ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _relation.dispose();
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref.read(authRepositoryProvider).updateNominee(
            name: _name.text.trim(),
            relation: _relation.text.trim(),
            mobile: _mobile.text.trim(),
          );
      ref.invalidate(userProfileProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nominee details saved.')),
      );
    } on AppException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ScrollPage(
        children: [
          const PageHeader(
            title: 'Nominee Details',
            subtitle:
                'Add a trusted person who can act for you if you are unable to.',
          ),
          const SizedBox(height: 16),
          SoftCard(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTextField(
                    hint: 'Nominee full name',
                    controller: _name,
                    validator: (value) => Validators.required(value, 'Name'),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    hint: 'Relationship (optional)',
                    controller: _relation,
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    hint: 'Nominee phone number (optional)',
                    controller: _mobile,
                    keyboardType: TextInputType.phone,
                    validator: (value) => value == null || value.trim().isEmpty
                        ? null
                        : Validators.phone(value),
                    textInputAction: TextInputAction.done,
                  ),
                  const SizedBox(height: 16),
                  AppButton(
                    label: _saving ? 'Saving…' : 'Save Nominee',
                    height: 48,
                    onPressed: _saving ? null : _save,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Your nominee information is private and is not shown on your public Sahayak profile.',
            style: AppText.caption,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          const Divider(color: AppColors.border),
        ],
      ),
    );
  }
}
