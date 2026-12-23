import 'package:flutter/material.dart' hide Text;
import 'package:sahayak/core/l10n/l10n.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/common.dart';

class ProfileStat {
  const ProfileStat(this.value, this.label);
  final String value;
  final String label;
}

/// Green gradient card at the top of the customer and partner profiles.
class ProfileHeaderCard extends StatelessWidget {
  const ProfileHeaderCard({
    super.key,
    required this.name,
    required this.line2,
    required this.line3,
    required this.stats,
    this.verifiedBadge = false,
    this.photoPath,
    this.onEdit,
    this.displayId,
    this.displayIdLabel,
  });

  final String name;
  final String line2;
  final String line3;
  final List<ProfileStat> stats;
  final bool verifiedBadge;
  final String? photoPath;
  final VoidCallback? onEdit;
  final String? displayId;
  final String? displayIdLabel;

  @override
  Widget build(BuildContext context) {
    return SoftCard(
      gradient: AppColors.bannerGradient,
      borderColor: null,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Row(
            children: [
              AvatarCircle(
                name: name,
                size: 54,
                ring: true,
                bg: Colors.white,
                photoPath: photoPath,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        if (verifiedBadge) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified,
                            size: 15,
                            color: AppColors.accent,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      line2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFFDDEFD8),
                      ),
                    ),
                    Text(
                      line3,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFFDDEFD8),
                      ),
                    ),
                  ],
                ),
              ),
              CircleIconButton(
                icon: Icons.edit_outlined,
                size: 38,
                semanticLabel: 'Edit profile',
                onTap: onEdit,
              ),
            ],
          ),
          if (displayId?.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${displayIdLabel ?? 'ID'}: $displayId',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFFDDEFD8),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: Colors.white.withValues(alpha: 0.18)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final s in stats)
                Expanded(
                  child: Column(
                    children: [
                      Text(
                        s.value,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.label,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: Color(0xFFDDEFD8),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
