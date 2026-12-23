import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../app/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/validators/validators.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/scroll_page.dart';
import '../../data/app_data_providers.dart';
import '../../data/faq_content.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _description = TextEditingController();
  String _category = 'Bookings & Schedule';
  bool _submitting = false;

  static const _categories = [
    'Bookings & Schedule',
    'Complaint',
    'Payments & Subscriptions',
    'Subscriptions & Razorpay',
    'Account & Verification',
    'Technical Issue',
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(_refreshTickets);
  }

  Future<void> _refreshTickets() async {
    try {
      await ref.read(supportTicketsProvider.notifier).refresh();
    } on Exception catch (error) {
      if (mounted) {
        showToast(context, 'Could not refresh support requests: $error');
      }
    }
  }

  @override
  void dispose() {
    _subject.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _emailSupport() =>
      _email(AppConstants.supportEmail, 'SAHAYAK Support Request');

  Future<void> _callSupport() async {
    final phone = AppConfig.runtimeSupportPhone.trim();
    if (phone.isEmpty) {
      showToast(context, 'Support phone number is not available.');
      return;
    }
    final dialable = phone.replaceAll(RegExp(r'[^\d+]'), '');
    try {
      final launched = await launchUrl(
        Uri(scheme: 'tel', path: dialable),
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        showToast(context, 'Could not open the phone app. Call $phone');
      }
    } on Exception catch (_) {
      if (mounted) showToast(context, 'Could not call support. Call $phone');
    }
  }

  Future<void> _email(String address, String subject) async {
    final uri = Uri(
      scheme: 'mailto',
      path: address,
      query: 'subject=${Uri.encodeComponent(subject)}',
    );
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        showToast(context, 'Could not open email app. Email $address');
      }
    } catch (_) {
      if (mounted) {
        showToast(context, 'Email $address for support.');
      }
    }
  }

  Future<void> _submitTicket() async {
    if (_submitting) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final ticket = await ref.read(supportTicketsProvider.notifier).submit(
            category: _category,
            subject: _subject.text,
            description: _description.text,
          );
      if (!mounted) return;
      _subject.clear();
      _description.clear();
      setState(() => _submitting = false);
      await showSuccessDialog(
        context,
        title: 'Support Request Submitted',
        message:
            'Reference ${ticket.reference}. Our support team will respond shortly.',
      );
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _submitting = false);
      showToast(context, 'Could not send your request: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider).role;
    final tickets = ref.watch(supportTicketsProvider);
    final faqs = role == UserRole.partner
        ? FaqContent.partnerFaqs
        : FaqContent.customerFaqs;

    return Scaffold(
      body: ScrollPage(
        onRefresh: _refreshTickets,
        children: [
          const PageHeader(
            title: 'Help & Support',
            subtitle: 'FAQs, contact options & issue tracking',
          ),
          const SectionHeader('Contact Us'),
          MenuCard(
            children: [
              MenuRow(
                icon: Icons.phone_outlined,
                title: 'Call Support',
                subtitle: AppConfig.runtimeSupportPhone,
                onTap: _callSupport,
              ),
              MenuRow(
                icon: Icons.mail_outline,
                title: 'Email Support',
                subtitle: AppConstants.supportEmail,
                showDivider: false,
                onTap: _emailSupport,
              ),
              MenuRow(
                icon: Icons.info_outline,
                title: 'General Enquiries',
                subtitle: AppConstants.infoEmail,
                showDivider: false,
                onTap: () => _email(AppConstants.infoEmail, 'SAHAYAK Enquiry'),
              ),
            ],
          ),
          const SectionHeader('Frequently Asked Questions'),
          FaqList(items: faqs),
          const SectionHeader('Report an Issue'),
          SoftCard(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _category,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.md),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      for (final c in _categories)
                        DropdownMenuItem(value: c, child: Text(c)),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _category = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    hint: 'Subject',
                    controller: _subject,
                    validator: (v) => Validators.required(v, 'Subject'),
                  ),
                  const SizedBox(height: 10),
                  AppTextField(
                    hint: 'Describe your issue in detail...',
                    controller: _description,
                    maxLines: 3,
                    validator: (v) => (v == null || v.trim().length < 10)
                        ? 'Enter at least 10 characters'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: _submitting ? 'Submitting...' : 'Submit Request',
                    onPressed: _submitting ? null : _submitTicket,
                  ),
                ],
              ),
            ),
          ),
          const SectionHeader('Your Support Requests'),
          for (final t in tickets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SoftCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(t.subject, style: AppText.title),
                        ),
                        Tag(
                          _statusLabel(t.status),
                          bg: switch (t.status) {
                            SupportTicketStatus.resolved => AppColors.successBg,
                            SupportTicketStatus.closed => AppColors.border,
                            _ => AppColors.infoBg,
                          },
                          fg: switch (t.status) {
                            SupportTicketStatus.resolved => AppColors.success,
                            SupportTicketStatus.closed => AppColors.muted,
                            _ => AppColors.info,
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${t.reference} · ${t.category} · ${formatWhen(t.createdAt)}',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _statusLabel(SupportTicketStatus status) => switch (status) {
        SupportTicketStatus.open => 'OPEN',
        SupportTicketStatus.inProgress => 'IN PROGRESS',
        SupportTicketStatus.resolved => 'RESOLVED',
        SupportTicketStatus.closed => 'CLOSED',
      };
}
