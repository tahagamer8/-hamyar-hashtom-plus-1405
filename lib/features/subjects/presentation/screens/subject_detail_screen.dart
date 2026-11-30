import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamyar_hashtom_plus/core/constants/app_feature.dart';
import 'package:hamyar_hashtom_plus/core/router/app_routes.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_colors.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/core/widgets/error_retry_view.dart';
import 'package:hamyar_hashtom_plus/core/widgets/icon_badge.dart';
import 'package:hamyar_hashtom_plus/features/quiz/domain/mcq_level.dart';
import 'package:hamyar_hashtom_plus/features/quiz/domain/subject_pack.dart';
import 'package:hamyar_hashtom_plus/features/quiz/presentation/providers/quiz_providers.dart';
import 'package:hamyar_hashtom_plus/features/subjects/domain/entities/subject.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/providers/subjects_providers.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/utils/subject_style.dart';

class SubjectDetailScreen extends ConsumerWidget {
  const SubjectDetailScreen({super.key, required this.subjectId});

  final String subjectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjectAsync = ref.watch(subjectProvider(subjectId));
    return Scaffold(
      appBar: AppBar(title: Text(subjectAsync.value?.title ?? 'درس')),
      body: subjectAsync.when(
        data: (subject) => subject == null
            ? const Center(child: Text('درس موردنظر پیدا نشد'))
            : _SubjectBody(subject: subject),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => ErrorRetryView(
          message: 'خطا در بارگذاری درس',
          onRetry: () => ref.invalidate(subjectProvider(subjectId)),
        ),
      ),
    );
  }
}

class _SubjectBody extends ConsumerWidget {
  const _SubjectBody({required this.subject});
  final Subject subject;

  static Key get intermediateKey => const ValueKey('subject-mcq-intermediate');
  static Key get advancedKey => const ValueKey('subject-mcq-advanced');
  static Key get videosKey => const ValueKey('subject-videos');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final style = styleForSubject(subject.id);
    final sections =
        AppFeature.values.where((feature) => feature.isSubjectSection);
    // Darkened so the white banner text stays readable on light accents.
    final bannerStart = Color.lerp(style.color, Colors.black, 0.35)!;
    final bannerEnd = Color.lerp(style.color, Colors.black, 0.55)!;

    final packs = ref.watch(subjectPacksProvider);
    SubjectPack? pack;
    for (final item in packs.valueOrNull ?? const <SubjectPack>[]) {
      if (item.id == subject.id) {
        pack = item;
      }
    }
    final loading = packs.isLoading && !packs.hasValue;
    final intermediate = pack?.countFor(McqLevel.intermediate) ?? 0;
    final advanced = pack?.countFor(McqLevel.advanced) ?? 0;

    String mcqSubtitle(int count) {
      if (count > 0) {
        return '$count سؤال';
      }
      return loading ? 'در حال بارگذاری...' : 'هنوز سؤالی ثبت نشده است';
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg + 2),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [bannerStart, bannerEnd],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(50),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(style.icon, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subject.title,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(color: Colors.white),
                    ),
                    Text(
                      subject.description,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: Colors.white.withAlpha(235)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text('محتوای درس', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        for (final feature in sections)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ActionTile(
              icon: feature.icon,
              color: feature.color,
              title: feature.title,
              onTap: () => context.push('/subjects/${subject.id}/${feature.name}'),
            ),
          ),
        const SizedBox(height: 10),
        Text('تمرین و آزمون', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ActionTile(
            key: intermediateKey,
            icon: Icons.tune_rounded,
            color: const Color(0xFF4F46E5),
            title: 'تمرین چندگزینه‌ای — متوسط',
            subtitle: mcqSubtitle(intermediate),
            onTap: intermediate > 0
                ? () => context.push(
                      AppRoutes.mcqPractice(McqLevel.intermediate.id, subject.id),
                    )
                : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _ActionTile(
            key: advancedKey,
            icon: Icons.bolt_rounded,
            color: const Color(0xFFE11D48),
            title: 'تمرین چندگزینه‌ای — پیشرفته',
            subtitle: mcqSubtitle(advanced),
            onTap: advanced > 0
                ? () => context.push(
                      AppRoutes.mcqPractice(McqLevel.advanced.id, subject.id),
                    )
                : null,
          ),
        ),
        const SizedBox(height: 10),
        Text('منابع تکمیلی', style: theme.textTheme.titleMedium),
        const SizedBox(height: 12),
        const _ActionTile(
          key: ValueKey('subject-videos'),
          icon: Icons.play_circle_rounded,
          color: Color(0xFFDC2626),
          title: 'ویدیوهای آموزشی',
          subtitle: 'ویدیویی برای این درس هنوز اضافه نشده است',
          badge: 'به‌زودی',
        ),
      ],
    );
  }
}

/// One row of the subject page. A null [onTap] means the item is unavailable:
/// it is dimmed, shows a lock or a badge and does nothing when tapped.
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.onTap,
    this.badge,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final enabled = onTap != null;
    final radius = BorderRadius.circular(AppRadius.md + 2);
    return Material(
      color: AppColors.card(context),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: colors.outlineVariant.withAlpha(90)),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Opacity(
                opacity: enabled ? 1 : 0.55,
                child: IconBadge(icon: icon, color: color, size: 42),
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: enabled ? null : colors.onSurfaceVariant,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
              if (badge != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colors.secondaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSecondaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                Icon(
                  enabled
                      ? Icons.chevron_left_rounded
                      : Icons.lock_outline_rounded,
                  size: enabled ? 24 : 18,
                  color: colors.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
