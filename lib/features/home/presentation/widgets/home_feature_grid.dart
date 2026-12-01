import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamyar_hashtom_plus/core/constants/app_feature.dart';
import 'package:hamyar_hashtom_plus/core/router/app_routes.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_colors.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/core/widgets/icon_badge.dart';

/// Quick access to the learning sections as a swipeable row of cards.
///
/// The cards keep one fixed width and take their height from the text scale,
/// so large fonts never overflow them.
class HomeFeatureGrid extends StatelessWidget {
  const HomeFeatureGrid({super.key});

  static const double cardWidth = 150;

  static Key cardKey(AppFeature feature) =>
      ValueKey('home-feature-${feature.name}');

  @override
  Widget build(BuildContext context) {
    final height = _FeatureCard.extentFor(context);
    return SizedBox(
      height: height,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
        child: Row(
          children: [
            for (final feature in AppFeature.values)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 10),
                child: SizedBox(
                  width: cardWidth,
                  height: height,
                  child: _FeatureCard(
                    key: cardKey(feature),
                    feature: feature,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({super.key, required this.feature});

  final AppFeature feature;

  static const double _titleSize = 14;
  static const double _titleHeight = 1.45;
  static const double _descSize = 11.5;
  static const double _descHeight = 1.4;

  /// Card height at the current text scale: padding, badge, title, two lines
  /// of description.
  static double extentFor(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return 28 +
        40 +
        8 +
        scaler.scale(_titleSize) * _titleHeight +
        2 +
        scaler.scale(_descSize) * _descHeight * 2 +
        2;
  }

  // The step-by-step section holds one worked example and suggested steps per
  // chapter, not textbook answer keys, so its description says exactly that.
  String get _description => switch (feature) {
        AppFeature.lessons => 'فصل‌ها را درس‌به‌درس یاد بگیر',
        AppFeature.notes => 'خلاصه‌ها و نکته‌های امتحانی',
        AppFeature.solutions => 'مثال و مراحل کار هر فصل',
        AppFeature.sampleExams => 'سؤال‌های طبقه‌بندی‌شده با پاسخ',
        AppFeature.quiz => 'خودت را با آزمون بسنج',
        AppFeature.favorites => 'مطالب مهمت را یک‌جا ببین',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.lg);
    return Material(
      color: AppColors.card(context),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: feature.color.withAlpha(70)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: () {
          if (feature == AppFeature.favorites) {
            context.go(AppRoutes.favorites);
          } else {
            context.push(AppRoutes.featureSubjects(feature.name));
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconBadge(icon: feature.icon, color: feature.color, size: 40),
              const SizedBox(height: AppSpace.sm),
              Text(
                feature.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: _titleSize,
                  height: _titleHeight,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _description,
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
        ),
      ),
    );
  }
}
