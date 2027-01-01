import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../theme/live_jobs_theme.dart';

void popOrGoToLiveJobsDashboard(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go('/live-jobs');
  }
}

class LiveJobsLoadingState extends StatelessWidget {
  const LiveJobsLoadingState({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 3,
            color: LiveJobsColors.primaryDarkGreen,
          ),
        ),
      );
}

class LiveJobsErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;

  const LiveJobsErrorState({
    super.key,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: LiveJobsCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 32,
                color: LiveJobsColors.statusDueText,
              ),
              const SizedBox(height: 10),
              const Text(
                'Live Work data could not be loaded.',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                error.toString(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: LiveJobsColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              LiveJobsPrimaryButton(label: 'Retry', onPressed: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}

class LiveJobsCircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool showDotBadge;
  final Color? backgroundColor;

  const LiveJobsCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.showDotBadge = false,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(LiveJobsDimens.pillRadius),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: backgroundColor ?? LiveJobsColors.cardWhite,
                  shape: BoxShape.circle,
                  border: Border.all(color: LiveJobsColors.borderLight),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: LiveJobsColors.textPrimary,
                ),
              ),
              if (showDotBadge)
                Positioned(
                  top: 2,
                  right: 2,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: const Color(0xFF16A34A),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class LiveJobsStatusPill extends StatelessWidget {
  final String label;
  final Color backgroundColor;
  final Color textColor;

  const LiveJobsStatusPill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.textColor,
  });

  factory LiveJobsStatusPill.green(String label) => LiveJobsStatusPill(
        label: label,
        backgroundColor: LiveJobsColors.accentBrightGreen,
        textColor: LiveJobsColors.primaryDarkGreen,
      );

  factory LiveJobsStatusPill.softGreen(String label) => LiveJobsStatusPill(
        label: label,
        backgroundColor: LiveJobsColors.softGreenSurface,
        textColor: LiveJobsColors.primaryDarkGreen,
      );

  factory LiveJobsStatusPill.neutral(String label) => LiveJobsStatusPill(
        label: label,
        backgroundColor: LiveJobsColors.statusNeutralBg,
        textColor: LiveJobsColors.statusNeutralText,
      );

  factory LiveJobsStatusPill.due(String label) => LiveJobsStatusPill(
        label: label,
        backgroundColor: LiveJobsColors.statusDueBg,
        textColor: LiveJobsColors.statusDueText,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(LiveJobsDimens.pillRadius),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}

class LiveJobsFilterChipRow extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const LiveJobsFilterChipRow({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: labels.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = index == selectedIndex;
          return GestureDetector(
            onTap: () => onSelected(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: isSelected
                    ? LiveJobsColors.primaryDarkGreen
                    : LiveJobsColors.cardWhite,
                borderRadius: BorderRadius.circular(LiveJobsDimens.pillRadius),
                border: Border.all(
                  color: isSelected
                      ? LiveJobsColors.primaryDarkGreen
                      : LiveJobsColors.borderLight,
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                labels[index],
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? Colors.white : LiveJobsColors.textPrimary,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class LiveJobsInfoBanner extends StatelessWidget {
  final String? title;
  final String message;
  final IconData? icon;
  final bool highlightGreen;

  const LiveJobsInfoBanner({
    super.key,
    this.title,
    required this.message,
    this.icon,
    this.highlightGreen = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: highlightGreen
            ? LiveJobsColors.softGreenSurface
            : LiveJobsColors.innerSurface,
        borderRadius: BorderRadius.circular(LiveJobsDimens.innerRadius),
        border: Border.all(
          color: highlightGreen
              ? LiveJobsColors.softGreenBorder
              : LiveJobsColors.borderLight,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 18,
              color: LiveJobsColors.primaryDarkGreen,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null) ...[
                  Text(
                    title!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: LiveJobsColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                ],
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    color: LiveJobsColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class LiveJobsMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final bool valueFirst;
  final bool darkHighlight;

  const LiveJobsMetricTile({
    super.key,
    required this.label,
    required this.value,
    this.valueFirst = false,
    this.darkHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: darkHighlight
            ? LiveJobsColors.primaryDarkGreen
            : LiveJobsColors.cardWhite,
        borderRadius: BorderRadius.circular(LiveJobsDimens.innerRadius),
        border: Border.all(
          color: darkHighlight
              ? LiveJobsColors.primaryDarkGreen
              : LiveJobsColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment:
            valueFirst ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: valueFirst
            ? [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: darkHighlight
                        ? Colors.white
                        : LiveJobsColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: darkHighlight
                        ? Colors.white70
                        : LiveJobsColors.textSecondary,
                  ),
                ),
              ]
            : [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: darkHighlight
                        ? Colors.white70
                        : LiveJobsColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: darkHighlight
                        ? Colors.white
                        : LiveJobsColors.textPrimary,
                  ),
                ),
              ],
      ),
    );
  }
}

class LiveJobsAvatar extends StatelessWidget {
  final String initials;
  final double radius;
  final bool dark;

  const LiveJobsAvatar({
    super.key,
    required this.initials,
    this.radius = 16,
    this.dark = false,
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: dark
          ? LiveJobsColors.primaryDarkGreen
          : LiveJobsColors.softGreenSurface,
      child: Text(
        initials,
        style: TextStyle(
          fontSize: radius * 0.72,
          fontWeight: FontWeight.w700,
          color: dark ? Colors.white : LiveJobsColors.primaryDarkGreen,
        ),
      ),
    );
  }
}

class LiveJobsCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;

  const LiveJobsCard({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: LiveJobsColors.cardWhite,
        borderRadius: BorderRadius.circular(LiveJobsDimens.cardRadius),
        border: Border.all(color: borderColor ?? LiveJobsColors.borderLight),
      ),
      child: child,
    );
  }
}

class LiveJobsPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? padding;
  final bool isLoading;

  const LiveJobsPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.padding,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: LiveJobsColors.primaryDarkGreen,
        disabledBackgroundColor: LiveJobsColors.statusNeutralBg,
        foregroundColor: Colors.white,
        disabledForegroundColor: LiveJobsColors.textSecondary,
        elevation: 0,
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading) ...[
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class LiveJobsOutlinedButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final EdgeInsetsGeometry? padding;
  final bool isLoading;

  const LiveJobsOutlinedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.padding,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: LiveJobsColors.textPrimary,
        backgroundColor: LiveJobsColors.cardWhite,
        side: const BorderSide(color: LiveJobsColors.borderLight),
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        shape: const StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (isLoading) ...[
            const SizedBox(
              width: 15,
              height: 15,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(
                  LiveJobsColors.primaryDarkGreen,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
