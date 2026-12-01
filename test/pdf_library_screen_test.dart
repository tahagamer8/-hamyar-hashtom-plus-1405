import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/app.dart';
import 'package:hamyar_hashtom_plus/core/router/app_router.dart';
import 'package:hamyar_hashtom_plus/core/router/app_routes.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_theme.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_strings.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/providers/pdf_providers.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/screens/pdf_library_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_pdf_repository.dart';

Widget _app(
  FakePdfRepository repository, {
  ThemeData? theme,
  double textScale = 1,
}) =>
    ProviderScope(
      overrides: [pdfRepositoryProvider.overrideWithValue(repository)],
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
        home: const PdfLibraryScreen(),
      ),
    );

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

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('shows what the build bundles and what is saved',
      (tester) async {
    _setViewSize(tester, const Size(400, 6000));
    final repository = FakePdfRepository(saved: SavedPdf(File('/f'), 2048));
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    // Five combined files plus five per subject.
    final subjects = find.byType(ExpansionTile).evaluate().length;
    expect(subjects, greaterThanOrEqualTo(12));
    final total = 5 + 5 * subjects;
    expect(find.text(PdfStrings.libraryBundled(total, total)), findsOneWidget);
    expect(find.text(PdfStrings.librarySaved(1, 2048)), findsOneWidget);
    expect(find.text('مرکز فایل‌های PDF پایه هشتم'), findsOneWidget);
    // The library does not link to itself.
    expect(find.text(PdfStrings.libraryLink), findsNothing);
  });

  testWidgets('says plainly when this build bundles no PDF', (tester) async {
    _setViewSize(tester, const Size(400, 6000));
    await tester.pumpWidget(_app(FakePdfRepository(bundled: false)));
    await tester.pumpAndSettle();

    expect(find.text(PdfStrings.libraryNoneBundled), findsOneWidget);
    expect(find.text(PdfStrings.unavailable), findsWidgets);
    final deleteAll = tester.widget<OutlinedButton>(
      find.bySubtype<OutlinedButton>().first,
    );
    expect(deleteAll.onPressed, isNull);
  });

  testWidgets('removes every saved copy after a confirmation', (tester) async {
    _setViewSize(tester, const Size(400, 6000));
    final repository = FakePdfRepository(saved: SavedPdf(File('/f'), 2048));
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.text(PdfStrings.deleteAll));
    await tester.pumpAndSettle();
    expect(find.text(PdfStrings.deleteAllTitle), findsOneWidget);

    // Cancelling keeps everything.
    await tester.tap(find.text(PdfStrings.cancel));
    await tester.pumpAndSettle();
    expect(repository.deleteAllCalls, 0);
    expect(repository.hasSaved, isTrue);

    await tester.tap(find.text(PdfStrings.deleteAll));
    await tester.pumpAndSettle();
    await tester.tap(find.text(PdfStrings.delete));
    await tester.pumpAndSettle();

    expect(repository.deleteAllCalls, 1);
    expect(repository.hasSaved, isFalse);
    expect(find.text(PdfStrings.librarySaved(0, 0)), findsOneWidget);
  });

  testWidgets('a subject section lists its five documents', (tester) async {
    _setViewSize(tester, const Size(400, 6000));
    await tester.pumpWidget(_app(FakePdfRepository()));
    await tester.pumpAndSettle();

    final first = find.byType(ExpansionTile).first;
    await tester.ensureVisible(first);
    await tester.tap(first);
    await tester.pumpAndSettle();

    // The combined card shows five documents; the open section adds five.
    expect(find.text(PdfStrings.open), findsNWidgets(10));
  });

  for (final size in const [Size(320, 640), Size(400, 800)]) {
    for (final dark in const [false, true]) {
      testWidgets(
        'fits at ${size.width.toInt()}px, text x1.6, ${dark ? 'dark' : 'light'}',
        (tester) async {
          _setViewSize(tester, size);
          await tester.pumpWidget(_app(
            FakePdfRepository(saved: SavedPdf(File('/f'), 1500000)),
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            textScale: 1.6,
          ));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          final first = find.byType(ExpansionTile).first;
          await tester.ensureVisible(first);
          await tester.tap(first);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  group('navigation', () {
    testWidgets('the home PDF card opens the library', (tester) async {
      _setViewSize(tester, const Size(400, 3600));
      await tester.pumpWidget(const ProviderScope(child: HamyarApp()));
      await _pumpFrames(tester);

      final link = find.text(PdfStrings.libraryLink);
      expect(link, findsOneWidget);
      await tester.ensureVisible(link);
      await tester.tap(link);
      await _pumpFrames(tester);
      expect(find.byType(PdfLibraryScreen), findsOneWidget);

      await tester.tap(find.byType(BackButton));
      await _pumpFrames(tester);
      expect(find.byType(PdfLibraryScreen), findsNothing);
    });

    testWidgets('the library has its own route', (tester) async {
      _setViewSize(tester, const Size(400, 1200));
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: const HamyarApp(),
      ));
      await _pumpFrames(tester);

      container.read(appRouterProvider).go(AppRoutes.pdfLibrary);
      await _pumpFrames(tester);
      expect(find.byType(PdfLibraryScreen), findsOneWidget);
      expect(find.text('صفحه‌ای پیدا نشد'), findsNothing);
    });
  });
}
