import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/routes/route_names.dart';
import '../errors/app_exceptions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';
import 'app_dialogs.dart';
import 'common.dart';

Future<bool> runUserAction(
  BuildContext context,
  FutureOr<void> Function() action, {
  String? success,
}) async {
  try {
    await action();
    if (context.mounted && success != null) showToast(context, success);
    return true;
  } on AppException catch (error) {
    final message = error.message.toLowerCase();
    if (context.mounted &&
        (message.contains('free booking acceptances are used') ||
            message.contains('booking subscription is required'))) {
      await showAppAlertDialog(
        context,
        title: 'Free acceptances used',
        message:
            'Your 3 free booking acceptances are used. Choose a subscription to accept more bookings.',
        primaryLabel: 'Choose Plan',
        onPrimary: () => context.push(RouteNames.subscriptions),
      );
    } else if (context.mounted) {
      showToast(context, error.message);
    }
  } catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack),
    );
    if (context.mounted) {
      showToast(context, 'Something went wrong. Please try again.');
    }
  }
  return false;
}

/// Renders the loading / error / empty / data states of an [AsyncValue]
/// in a consistent way across the app.
class AsyncBody<T> extends StatelessWidget {
  const AsyncBody({
    super.key,
    required this.value,
    required this.builder,
    required this.onRetry,
    this.isEmpty,
    this.emptyTitle = 'Nothing here yet',
    this.emptyMessage = '',
    this.emptyIcon = Icons.search_off,
    this.skeletonCount = 3,
    this.skeletonHeight = 84,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final bool Function(T data)? isEmpty;
  final String emptyTitle;
  final String emptyMessage;
  final IconData emptyIcon;
  final int skeletonCount;
  final double skeletonHeight;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => Column(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                SizedBox(width: 10),
                Text('Loading…', style: AppText.caption),
              ],
            ),
          ),
          SkeletonList(count: skeletonCount, height: skeletonHeight),
        ],
      ),
      error: (e, _) => ErrorState(error: e, onRetry: onRetry),
      data: (data) {
        if (isEmpty != null && isEmpty!(data)) {
          return EmptyState(
            icon: emptyIcon,
            title: emptyTitle,
            message: emptyMessage,
          );
        }
        return builder(data);
      },
    );
  }
}

class SkeletonList extends StatefulWidget {
  const SkeletonList({super.key, this.count = 3, this.height = 84});
  final int count;
  final double height;

  @override
  State<SkeletonList> createState() => _SkeletonListState();
}

class _SkeletonListState extends State<SkeletonList>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.45, end: 1).animate(_controller),
      child: Column(
        children: [
          for (var i = 0; i < widget.count; i++)
            Container(
              height: widget.height,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.chip,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
            ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message = '',
  });
  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.chip,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 26),
          ),
          const SizedBox(height: 14),
          Text(title, style: AppText.h2, textAlign: TextAlign.center),
          if (message.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(message, style: AppText.body, textAlign: TextAlign.center),
          ],
        ],
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final isNetwork = error is NetworkException;
    final notFound = error is NotFoundException;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: SoftCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: AppColors.panel,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isNetwork ? Icons.wifi_off : Icons.error_outline,
                color: AppColors.muted,
                size: 26,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isNetwork
                  ? 'Connection problem'
                  : notFound
                  ? 'We could not find that'
                  : 'Something went wrong',
              style: AppText.h2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              error is AppException
                  ? (error as AppException).message
                  : 'Something went wrong. Please try again in a moment.',
              style: AppText.body,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            AppButton(label: 'Retry', icon: Icons.refresh, onPressed: onRetry),
            if (!isNetwork) ...[
              const SizedBox(height: 6),
              TextButton(
                onPressed: () => showReportIssueDialog(context),
                child: const Text(
                  'Report an issue',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
