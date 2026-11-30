import 'package:flutter/material.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_colors.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/core/widgets/icon_badge.dart';
import 'package:hamyar_hashtom_plus/features/subjects/domain/entities/subject.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/utils/subject_style.dart';

/// Compact subject tile: a tinted icon above a two-line title.
///
/// Grids that hold these tiles must use [extentFor] as the row height. It
/// follows the user's text scale, so a larger font grows the tile instead of
/// overflowing it.
class SubjectTile extends StatelessWidget {
  const SubjectTile({super.key, required this.subject, required this.onTap});

  final Subject subject;
  final VoidCallback onTap;

  static const double labelFontSize = 12.5;
  static const double labelLineHeight = 1.5;
  static const int labelLines = 2;
  static const double badgeSize = 44;
  static const double verticalPadding = 14;

  static Key keyFor(String subjectId) => ValueKey('subject-tile-$subjectId');

  /// Tile height at the current text scale.
  static double extentFor(BuildContext context) {
    final fontSize = MediaQuery.textScalerOf(context).scale(labelFontSize);
    return verticalPadding * 2 +
        badgeSize +
        8 +
        fontSize * labelLineHeight * labelLines +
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
        key: keyFor(subject.id),
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.sm,
            vertical: verticalPadding,
          ),
          child: Column(
            children: [
              IconBadge(icon: style.icon, color: style.color, size: badgeSize),
              const SizedBox(height: AppSpace.sm),
              Expanded(
                child: Text(
                  subject.title,
                  maxLines: labelLines,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: labelFontSize,
                    height: labelLineHeight,
                    fontWeight: FontWeight.w700,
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
