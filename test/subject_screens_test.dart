import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_theme.dart';
import 'package:hamyar_hashtom_plus/core/theme/theme_mode_provider.dart';
import 'package:hamyar_hashtom_plus/features/favorites/presentation/screens/favorites_screen.dart';
import 'package:hamyar_hashtom_plus/features/quiz/presentation/providers/quiz_providers.dart';
import 'package:hamyar_hashtom_plus/features/quiz/presentation/screens/mcq_practice_screen.dart';
import 'package:hamyar_hashtom_plus/features/settings/presentation/screens/settings_screen.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/screens/feature_subjects_screen.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/screens/subject_detail_screen.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/screens/subjects_screen.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/widgets/subject_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/quiz_fixtures.dart';

void _setViewSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _pumpFrames(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 7; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Widget _host(
  Widget home, {
  ThemeData? theme,
  double textScale = 1,
  List<Override> overrides = const [],
}) =>
    ProviderScope(
      overrides: overrides,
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
        home: home,
      ),
    );

List<Override> get _fixtures => [
      subjectPacksProvider.overrideWith((ref) async => fixturePacks()),
    ];

Widget _routerApp(String initial) {
  final router = GoRouter(
    initialLocation: initial,
    routes: [
      GoRoute(
        path: '/subjects/:subjectId',
        builder: (context, state) =>
            SubjectDetailScreen(subjectId: state.pathParameters['subjectId']!),
      ),
      GoRoute(
        path: '/mcq-tests/:levelId/:subjectId',
        builder: (context, state) => McqPracticeScreen(
          levelId: state.pathParameters['levelId']!,
          subjectId: state.pathParameters['subjectId']!,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  return ProviderScope(
    overrides: _fixtures,
    child: MaterialApp.router(
      routerConfig: router,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
    ),
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('subject lists never overflow', () {
    for (final size in const [Size(320, 640), Size(400, 900)]) {
      for (final scale in const [1.0, 1.6]) {
        for (final dark in const [false, true]) {
          testWidgets(
            'subjects and feature chooser at ${size.width.toInt()}px, '
            'text x$scale, ${dark ? 'dark' : 'light'}',
            (tester) async {
              _setViewSize(tester, size);
              final theme = dark ? AppTheme.dark() : AppTheme.light();
              for (final screen in <Widget>[
                const SubjectsScreen(),
                const FeatureSubjectsScreen(featureId: 'notes'),
              ]) {
                await tester.pumpWidget(
                  _host(screen, theme: theme, textScale: scale),
                );
                await tester.pumpAndSettle();
                expect(tester.takeException(), isNull);
                expect(find.byType(SubjectCard), findsWidgets);
              }
            },
          );
        }
      }
    }

    testWidgets('the subject list shows all thirteen subjects',
        (tester) async {
      _setViewSize(tester, const Size(400, 4000));
      await tester.pumpWidget(_host(const SubjectsScreen()));
      await tester.pumpAndSettle();
      expect(find.byType(SubjectCard), findsNWidgets(13));
    });
  });

  group('subject page', () {
    testWidgets('offers real MCQ practice with question counts',
        (tester) async {
      _setViewSize(tester, const Size(400, 1600));
      await tester.pumpWidget(_routerApp('/subjects/math'));
      await tester.pumpAndSettle();

      expect(find.text('تمرین چندگزینه‌ای — متوسط'), findsOneWidget);
      expect(find.text('12 سؤال'), findsOneWidget);
      expect(find.text('2 سؤال'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('subject-mcq-intermediate')));
      await _pumpFrames(tester);
      expect(find.byType(McqPracticeScreen), findsOneWidget);
      expect(find.text('1 از 10'), findsOneWidget);
    });

    testWidgets('a subject without questions disables practice honestly',
        (tester) async {
      _setViewSize(tester, const Size(400, 1600));
      await tester.pumpWidget(_routerApp('/subjects/art'));
      await tester.pumpAndSettle();

      expect(find.text('هنوز سؤالی ثبت نشده است'), findsNWidgets(2));
      await tester.tap(find.byKey(const ValueKey('subject-mcq-intermediate')));
      await _pumpFrames(tester);
      expect(find.byType(McqPracticeScreen), findsNothing);
      expect(find.byType(SubjectDetailScreen), findsOneWidget);
    });

    testWidgets('videos are labelled as not available yet', (tester) async {
      _setViewSize(tester, const Size(400, 1600));
      await tester.pumpWidget(_routerApp('/subjects/math'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('subject-videos')), findsOneWidget);
      expect(find.text('به‌زودی'), findsOneWidget);
      expect(find.text('ویدیویی برای این درس هنوز اضافه نشده است'), findsOneWidget);
    });

    for (final dark in const [false, true]) {
      testWidgets('subject page fits at 320px, text x1.6, '
          '${dark ? 'dark' : 'light'}', (tester) async {
        _setViewSize(tester, const Size(320, 640));
        await tester.pumpWidget(_host(
          const SubjectDetailScreen(subjectId: 'science'),
          theme: dark ? AppTheme.dark() : AppTheme.light(),
          textScale: 1.6,
          overrides: _fixtures,
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('favorites and settings', () {
    testWidgets('empty favorites explain how to add one', (tester) async {
      await tester.pumpWidget(_host(
        const FavoritesScreen(),
        theme: AppTheme.dark(),
      ));
      await tester.pump();
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();
      expect(find.text('هنوز مطلبی نشان نکرده‌ای.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('settings switch the theme mode and state the privacy',
        (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (context, child) => Directionality(
            textDirection: TextDirection.rtl,
            child: child!,
          ),
          home: const SettingsScreen(),
        ),
      ));
      await tester.pump();

      expect(find.text('حریم خصوصی'), findsOneWidget);
      await tester.tap(find.text('تاریک'));
      await tester.pump();
      expect(container.read(themeModeProvider), ThemeMode.dark);
      await tester.tap(find.text('روشن'));
      await tester.pump();
      expect(container.read(themeModeProvider), ThemeMode.light);
    });
  });
}
