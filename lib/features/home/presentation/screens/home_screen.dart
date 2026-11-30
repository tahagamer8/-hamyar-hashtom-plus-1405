import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamyar_hashtom_plus/core/router/app_routes.dart';
import 'package:hamyar_hashtom_plus/core/widgets/section_header.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/widgets/learning_pdfs_card.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/exam_sections_card.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/home_feature_grid.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/home_header.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/home_subjects_grid.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/home_tools_row.dart';

/// Home: the grade-eight subjects come first, then the learning sections,
/// the exam sections, the study tools and, last, the offline PDF library.
///
/// The page is a plain scroll view with a column, not a lazy list, so every
/// section is always built and reachable by tests and screen readers.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const HomeHeader(),
            SectionHeader(
              title: 'درس‌های پایه هشتم',
              actionLabel: 'همه درس‌ها',
              onAction: () => context.go(AppRoutes.subjects),
            ),
            const HomeSubjectsGrid(),
            const SectionHeader(title: 'دسترسی سریع'),
            const HomeFeatureGrid(),
            const SectionHeader(title: 'آزمون و تمرین'),
            const ExamSectionsCard(),
            const SectionHeader(title: 'ابزارهای یادگیری'),
            const HomeToolsRow(),
            const SectionHeader(title: 'منابع آفلاین'),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: LearningPdfsCard(),
            ),
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }
}
