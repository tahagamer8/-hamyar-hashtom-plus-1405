import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/app.dart';
import 'package:hamyar_hashtom_plus/core/constants/app_feature.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_theme.dart';
import 'package:hamyar_hashtom_plus/features/ai/presentation/screens/ai_chat_screen.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/exam_sections_card.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/home_feature_grid.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/home_subjects_grid.dart';
import 'package:hamyar_hashtom_plus/features/home/presentation/widgets/home_tools_row.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/screens/feature_subjects_screen.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/screens/subject_detail_screen.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/widgets/subject_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _subjectIds = [
  'math',
  'science',
  'persian',
  'writing',
  'arabic',
  'english',
  'english_workbook',
  'social',
  'religion',
  'quran',
  'thinking',
  'work',
  'art',
];

Future<void> _pumpFrames(WidgetTester tester) async {
  // Bounded pumping avoids hanging on repeating animations.
  await tester.pump();
  for (var i = 0; i < 7; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void _setViewSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// The four building blocks of the home page, hosted without the router.
Widget _sections({required ThemeData theme, double textScale = 1}) =>
    ProviderScope(
      child: MaterialApp(
        theme: theme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
        ),
        home: const Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                HomeSubjectsGrid(),
                SizedBox(height: 12),
                HomeFeatureGrid(),
                SizedBox(height: 12),
                ExamSectionsCard(),
                SizedBox(height: 12),
                HomeToolsRow(),
              ],
            ),
          ),
        ),
      ),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('home screen', () {
    testWidgets('lists every grade-eight subject, including Art',
        (tester) async {
      _setViewSize(tester, const Size(400, 3200));
      await tester.pumpWidget(const ProviderScope(child: HamyarApp()));
      await _pumpFrames(tester);

      for (final id in _subjectIds) {
        expect(find.byKey(SubjectTile.keyFor(id)), findsOneWidget, reason: id);
      }
    });

    testWidgets('sections follow the intended order', (tester) async {
      _setViewSize(tester, const Size(400, 3200));
      await tester.pumpWidget(const ProviderScope(child: HamyarApp()));
      await _pumpFrames(tester);

      double top(Finder finder) {
        expect(finder, findsOneWidget);
        return tester.getTopLeft(finder).dy;
      }

      final subjects = top(find.byKey(SubjectTile.keyFor('math')));
      final quickAccess = top(find.text('دسترسی سریع'));
      final exams = top(find.byType(ExamSectionsCard));
      final tools = top(find.text('ابزارهای یادگیری'));
      final pdfs = top(find.text('مرکز فایل‌های PDF پایه هشتم'));
      expect(subjects, lessThan(quickAccess));
      expect(quickAccess, lessThan(exams));
      expect(exams, lessThan(tools));
      expect(tools, lessThan(pdfs));
    });

    testWidgets('the PDF library is not the main content', (tester) async {
      _setViewSize(tester, const Size(400, 3200));
      await tester.pumpWidget(const ProviderScope(child: HamyarApp()));
      await _pumpFrames(tester);

      final subjectsTop =
          tester.getTopLeft(find.byKey(SubjectTile.keyFor('math'))).dy;
      final pdfsTop = tester
          .getTopLeft(find.text('مرکز فایل‌های PDF پایه هشتم'))
          .dy;
      // The subjects start within the first screen of a typical phone.
      expect(subjectsTop, lessThan(700));
      expect(pdfsTop, greaterThan(subjectsTop + 600));
    });

    testWidgets('a subject tile opens that subject', (tester) async {
      _setViewSize(tester, const Size(400, 3200));
      await tester.pumpWidget(const ProviderScope(child: HamyarApp()));
      await _pumpFrames(tester);

      await tester.tap(find.byKey(SubjectTile.keyFor('art')));
      await _pumpFrames(tester);
      expect(find.byType(SubjectDetailScreen), findsOneWidget);
    });

    testWidgets('a quick-access card opens its subject chooser',
        (tester) async {
      _setViewSize(tester, const Size(400, 3200));
      await tester.pumpWidget(const ProviderScope(child: HamyarApp()));
      await _pumpFrames(tester);

      await tester
          .tap(find.byKey(HomeFeatureGrid.cardKey(AppFeature.notes)));
      await _pumpFrames(tester);
      expect(find.byType(FeatureSubjectsScreen), findsOneWidget);
    });

    testWidgets('the study guide tool opens the guide', (tester) async {
      _setViewSize(tester, const Size(400, 3200));
      await tester.pumpWidget(const ProviderScope(child: HamyarApp()));
      await _pumpFrames(tester);

      await tester.tap(find.byKey(HomeToolsRow.aiKey));
      await _pumpFrames(tester);
      expect(find.byType(AiChatScreen), findsOneWidget);
    });
  });

  group('layout robustness', () {
    testWidgets('Persian RTL: the first card sits at the right edge',
        (tester) async {
      _setViewSize(tester, const Size(400, 1800));
      await tester.pumpWidget(_sections(theme: AppTheme.light()));
      await tester.pumpAndSettle();

      final first = tester
          .getTopRight(find.byKey(HomeFeatureGrid.cardKey(AppFeature.lessons)))
          .dx;
      final last = tester
          .getTopRight(
              find.byKey(HomeFeatureGrid.cardKey(AppFeature.favorites)))
          .dx;
      expect(first, greaterThan(200));
      expect(first, greaterThan(last));
    });

    for (final size in const [Size(320, 640), Size(400, 800)]) {
      for (final scale in const [1.0, 1.6]) {
        for (final dark in const [false, true]) {
          testWidgets(
            'home sections fit at ${size.width.toInt()}px, text x$scale, '
            '${dark ? 'dark' : 'light'}',
            (tester) async {
              _setViewSize(tester, size);
              await tester.pumpWidget(_sections(
                theme: dark ? AppTheme.dark() : AppTheme.light(),
                textScale: scale,
              ));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              // Every subject is present and the page never scrolls sideways.
              for (final id in _subjectIds) {
                expect(find.byKey(SubjectTile.keyFor(id)), findsOneWidget);
              }
            },
          );
        }
      }
    }
  });
}
