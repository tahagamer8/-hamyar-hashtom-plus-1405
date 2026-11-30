import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamyar_hashtom_plus/core/router/app_routes.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/providers/subjects_providers.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/widgets/subject_tile.dart';

/// The main content of the home screen: every grade-eight subject as a tile.
class HomeSubjectsGrid extends ConsumerWidget {
  const HomeSubjectsGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subjects = ref.watch(subjectsProvider);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
      child: subjects.when(
        data: (items) => GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: items.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: SubjectTile.extentFor(context),
          ),
          itemBuilder: (context, index) {
            final subject = items[index];
            return SubjectTile(
              subject: subject,
              onTap: () => context.go(AppRoutes.subjectDetail(subject.id)),
            );
          },
        ),
        loading: () => const SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, stack) => Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.lg),
            child: Column(
              children: [
                const Text(
                  'بارگذاری فهرست درس‌ها ناموفق بود.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppSpace.md),
                FilledButton.tonal(
                  onPressed: () => ref.invalidate(subjectsProvider),
                  child: const Text('تلاش دوباره'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
