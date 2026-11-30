import 'package:flutter/material.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_colors.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/core/widgets/icon_badge.dart';
import 'package:hamyar_hashtom_plus/features/subjects/domain/entities/subject.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/utils/subject_style.dart';

/// Large subject card with a one-line title and a two-line description.
///
/// Grids that hold these cards must use [extentFor] as the row height. It
/// follows the user's text scale, so a larger font grows the card instead of
/// overflowing it.
class SubjectCard extends StatelessWidget {
  const SubjectCard({super.key, required this.subject, required this.onTap});

  final Subject subject;
  final VoidCallback onTap;

  static const double _titleSize = 16;
  static const double _titleHeight = 1.5;
  static const double _descSize = 12;
  static const double _descHeight = 1.55;

  /// Card height at the current text scale.
  static double extentFor(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return 28 +
        46 +
        12 +
        scaler.scale(_titleSize) * _titleHeight +
        2 +
        scaler.scale(_descSize) * _descHeight * 2 +
        2;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = styleForSubject(subject.id);
    final radius = BorderRadius.circular(AppRadius.lg);

    return Material(
      color: AppColors.card(context),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: theme.colorScheme.outlineVariant.withAlpha(90)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconBadge(icon: style.icon, color: style.color, size: 46),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subject.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: _titleSize,
                      height: _titleHeight,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subject.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: _descSize,
                      height: _descHeight,
                      color: theme.colorScheme.onSurfaceVariant,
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
