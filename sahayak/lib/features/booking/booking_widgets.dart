import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/async_states.dart';
import '../../data/models.dart';

/// Runs a booking action against the API and shows a friendly message when
/// the server rejects it, e.g. invalid transition, wrong OTP, not allowed.
Future<bool> runBookingAction(
  BuildContext context,
  FutureOr<void> Function() action, {
  String? success,
}) async {
  return runUserAction(context, action, success: success);
}

(Color bg, Color fg) statusColors(BookingStatus s) => switch (s) {
  BookingStatus.pending => (const Color(0xFFFEF3C7), const Color(0xFFB45309)),
  BookingStatus.accepted => (AppColors.infoBg, AppColors.info),
  BookingStatus.completed => (AppColors.successBg, AppColors.success),
  BookingStatus.declined ||
  BookingStatus.cancelled => (AppColors.errorBg, AppColors.error),
  _ => (AppColors.successBg, AppColors.success),
};

class StatusTag extends StatelessWidget {
  const StatusTag(this.status, {super.key});
  final BookingStatus status;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = statusColors(status);
    return Tag(status.label, bg: bg, fg: fg);
  }
}

/// List row used on both dashboards.
class BookingCard extends StatelessWidget {
  const BookingCard({
    super.key,
    required this.booking,
    required this.onTap,
    this.forPartner = false,
    this.trailing,
  });
  final Booking booking;
  final VoidCallback onTap;
  final bool forPartner;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final who = forPartner ? b.customerName : b.sahayakName;
    return SoftCard(
      radius: AppRadius.md,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Row(
        children: [
          AvatarCircle(name: who, size: 42),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(who, style: AppText.title.copyWith(fontSize: 13.5)),
                const SizedBox(height: 2),
                Text(
                  '${b.service} · ${rupees(b.finalAmount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.caption,
                ),
                const SizedBox(height: 2),
                Text(formatWhen(b.scheduledAt), style: AppText.caption),
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing ?? StatusTag(b.status),
        ],
      ),
    );
  }
}

/// Live elapsed time computed from the server start timestamp, so it stays
/// correct after the app is closed and reopened (not a local counter).
class ElapsedTimer extends StatefulWidget {
  const ElapsedTimer({
    super.key,
    required this.startedAt,
    this.color = AppColors.primary,
  });
  final DateTime startedAt;
  final Color color;

  @override
  State<ElapsedTimer> createState() => _ElapsedTimerState();
}

class _ElapsedTimerState extends State<ElapsedTimer> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = DateTime.now().difference(widget.startedAt);
    return Text(
      formatElapsed(d),
      style: AppText.mono(
        size: 30,
        color: widget.color,
        weight: FontWeight.w800,
      ),
    );
  }
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.icon, this.label, this.value, {super.key});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppText.caption),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: AppText.title.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Itemised bill from the completion details.
class BillSummary extends StatelessWidget {
  const BillSummary({super.key, required this.details, this.completedAt});
  final CompletionDetails details;
  final DateTime? completedAt;

  Widget _line(String label, int amount, {bool bold = false}) => Padding(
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

  @override
  Widget build(BuildContext context) {
    final d = details;
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (d.workDescription.trim().isNotEmpty) ...[
            const Text('Work performed', style: AppText.label),
            const SizedBox(height: 4),
            Text(
              d.workDescription,
              style: AppText.body.copyWith(color: AppColors.text),
            ),
          ],
          if (d.additionalWork.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Additional work', style: AppText.label),
            const SizedBox(height: 4),
            Text(
              d.additionalWork,
              style: AppText.body.copyWith(color: AppColors.text),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppColors.border),
          ),
          _line('Service charge', d.serviceAmount),
          for (final m in d.materials) _line(m.name, m.amount),
          if (d.additionalCharges > 0)
            _line('Additional charges', d.additionalCharges),
          const Divider(height: 14, color: AppColors.border),
          _line('Total', d.total, bold: true),
          if (completedAt != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Completed ${formatWhen(completedAt!)}',
                style: AppText.caption,
              ),
            ),
        ],
      ),
    );
  }
}

class BookingTimeline extends StatelessWidget {
  const BookingTimeline({super.key, required this.history});
  final List<StatusEvent> history;

  @override
  Widget build(BuildContext context) {
    final items = history
        .where(
          (e) =>
              e.status != BookingStatus.startOtpVerified &&
              e.status != BookingStatus.completionOtpVerified,
        )
        .toList();
    if (items.isEmpty) return const SizedBox.shrink();
    return SoftCard(
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: BoxDecoration(
                        color: i == items.length - 1
                            ? AppColors.primary
                            : AppColors.border,
                        shape: BoxShape.circle,
                      ),
                    ),
                    if (i != items.length - 1)
                      Container(width: 2, height: 28, color: AppColors.border),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            items[i].status.label,
                            style: AppText.title.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(formatWhen(items[i].at), style: AppText.caption),
                      ],
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Big OTP display for the customer.
class OtpDisplayCard extends StatelessWidget {
  const OtpDisplayCard({
    super.key,
    required this.title,
    required this.code,
    required this.hint,
    this.expiresAt,
    this.onRegenerate,
  });
  final String title;
  final String? code;
  final String hint;
  final DateTime? expiresAt;
  final VoidCallback? onRegenerate;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      gradient: AppColors.bannerGradient,
      borderColor: null,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 6),
          if (code != null)
            Text(
              code!.split('').join(' '),
              style: AppText.mono(
                size: 34,
                color: AppColors.accent,
                weight: FontWeight.w800,
              ),
            )
          else
            const Text(
              'OTP expired',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          const SizedBox(height: 6),
          Text(
            hint,
            style: const TextStyle(fontSize: 10.5, color: Color(0xFFDDEFD8)),
          ),
          if (expiresAt != null && code != null)
            Text(
              'Valid until ${formatTime(expiresAt!)}',
              style: const TextStyle(fontSize: 10.5, color: Color(0xFFDDEFD8)),
            ),
          if (code == null && onRegenerate != null) ...[
            const SizedBox(height: 10),
            AppButton(
              label: 'Generate new OTP',
              variant: AppButtonVariant.amber,
              height: 40,
              onPressed: onRegenerate,
            ),
          ],
        ],
      ),
    );
  }
}

/// OTP entry box for the Sahayak.
class OtpEntryCard extends StatefulWidget {
  const OtpEntryCard({
    super.key,
    required this.title,
    required this.buttonLabel,
    required this.onVerify,
    this.attemptsLeft,
  });
  final String title;
  final String buttonLabel;
  final Future<bool> Function(String code) onVerify;
  final int? attemptsLeft;

  @override
  State<OtpEntryCard> createState() => _OtpEntryCardState();
}

class _OtpEntryCardState extends State<OtpEntryCard> {
  final _controller = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_busy) return;
    final code = _controller.text.trim();
    if (code.length != 4) {
      showToast(context, 'Enter the 4-digit OTP.');
      return;
    }
    setState(() => _busy = true);
    final ok = await widget.onVerify(code);
    if (mounted) {
      setState(() => _busy = false);
      if (!ok) _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: AppText.title),
          const SizedBox(height: 4),
          Text(
            widget.attemptsLeft == null
                ? 'Ask the customer for the OTP shown in their app.'
                : 'Ask the customer for the OTP. ${widget.attemptsLeft} attempts left.',
            style: AppText.caption,
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            maxLength: 4,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: AppText.mono(size: 24),
            decoration: InputDecoration(
              counterText: '',
              hintText: '• • • •',
              filled: true,
              fillColor: AppColors.panel,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          AppButton(
            label: _busy ? 'Verifying...' : widget.buttonLabel,
            height: 46,
            onPressed: _busy ? null : _verify,
          ),
        ],
      ),
    );
  }
}

/// Shown before the completion OTP: stars are mandatory, the written review is optional.
class RatingCard extends StatefulWidget {
  const RatingCard({
    super.key,
    required this.sahayakName,
    required this.onSubmit,
  });
  final String sahayakName;
  final Future<bool> Function(int stars, String? review) onSubmit;

  @override
  State<RatingCard> createState() => _RatingCardState();
}

class _RatingCardState extends State<RatingCard> {
  final _review = TextEditingController();
  int _stars = 0;
  bool _busy = false;

  @override
  void dispose() {
    _review.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.onSubmit(_stars, _review.text);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Rate ${widget.sahayakName}', style: AppText.h2),
          const SizedBox(height: 2),
          const Text(
            'Please rate the work to get your completion OTP.',
            style: AppText.caption,
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  onPressed: _busy ? null : () => setState(() => _stars = i),
                  tooltip: '$i star${i == 1 ? '' : 's'}',
                  iconSize: 36,
                  icon: Icon(
                    i <= _stars
                        ? Icons.star_rounded
                        : Icons.star_outline_rounded,
                    color: const Color(0xFFF5A623),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AppTextField(
            hint: 'Write a review (optional)',
            icon: Icons.rate_review_outlined,
            controller: _review,
            maxLines: 3,
            maxLength: 500,
          ),
          const SizedBox(height: 10),
          AppButton(
            label: _busy ? 'Submitting...' : 'Submit rating',
            onPressed: _stars == 0 || _busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}
