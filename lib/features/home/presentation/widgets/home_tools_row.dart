import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamyar_hashtom_plus/core/router/app_routes.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_colors.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/core/widgets/icon_badge.dart';

/// Study planner and the on-device study guide, side by side.
class HomeToolsRow extends StatelessWidget {
  const HomeToolsRow({super.key});

  static const Key plannerKey = ValueKey('home-tool-planner');
  static const Key aiKey = ValueKey('home-tool-ai');

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _ToolTile(
                key: plannerKey,
                icon: Icons.event_note_rounded,
                color: const Color(0xFF0EA5A4),
                title: 'برنامه‌ریز مطالعه',
                subtitle: 'کارهای درسی‌ات را ثبت و پیگیری کن',
                onTap: () => context.push(AppRoutes.planner),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ToolTile(
                key: aiKey,
                icon: Icons.auto_awesome_rounded,
                color: const Color(0xFF7C3AED),
                title: 'راهنمای درسی فهمینو',
                subtitle: 'از محتوای درس‌ها پاسخ پیدا کن',
                onTap: () => context.push(AppRoutes.ai),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
            children: [
              IconBadge(icon: icon, color: color, size: 40),
              const SizedBox(height: AppSpace.md),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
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
