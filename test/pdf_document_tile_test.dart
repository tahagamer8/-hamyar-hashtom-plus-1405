import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_theme.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_document_ref.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_strings.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/widgets/pdf_document_tile.dart';

import 'helpers/fake_pdf_repository.dart';

final _document = PdfDocumentRef.subject('math', PdfKind.notes);

SavedPdf _saved(int bytes) => SavedPdf(File('/fake/saved.pdf'), bytes);

Widget _host(
  FakePdfRepository repository, {
  ThemeData? theme,
  double textScale = 1,
}) =>
    MaterialApp(
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        ),
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: PdfDocumentTile(
            document: _document,
            readerTitle: 'reader',
            repository: repository,
          ),
        ),
      ),
    );

bool _openEnabled(WidgetTester tester) =>
    tester.widget<OutlinedButton>(find.bySubtype<OutlinedButton>()).onPressed !=
    null;

bool _downloadEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(find.bySubtype<FilledButton>()).onPressed !=
    null;

void main() {
  testWidgets('starts in a checking state', (tester) async {
    await tester.pumpWidget(_host(FakePdfRepository()));
    expect(find.text(PdfStrings.checking), findsOneWidget);
    expect(_openEnabled(tester), isFalse);
    expect(_downloadEnabled(tester), isFalse);
  });

  testWidgets('an unavailable file says so and offers no working action',
      (tester) async {
    await tester.pumpWidget(_host(FakePdfRepository(bundled: false)));
    await tester.pump();

    expect(find.text(PdfStrings.unavailable), findsOneWidget);
    expect(_openEnabled(tester), isFalse);
    expect(_downloadEnabled(tester), isFalse);
    // The labels stay, so the screen layout is the same in every state.
    expect(find.text(PdfStrings.open), findsOneWidget);
    expect(find.text(PdfStrings.download), findsOneWidget);
  });

  testWidgets('a bundled file can be opened and downloaded', (tester) async {
    await tester.pumpWidget(_host(FakePdfRepository()));
    await tester.pump();

    expect(find.text(PdfStrings.bundled), findsOneWidget);
    expect(_openEnabled(tester), isTrue);
    expect(_downloadEnabled(tester), isTrue);
  });

  testWidgets('download shows progress and cannot be started twice',
      (tester) async {
    final repository = FakePdfRepository()..gate = Completer<SavedPdf>();
    await tester.pumpWidget(_host(repository));
    await tester.pump();

    await tester.tap(find.text(PdfStrings.download));
    await tester.pump();

    expect(find.text(PdfStrings.savingProgress(40)), findsOneWidget);
    final bar = tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(0.4, 0.001));
    expect(find.text(PdfStrings.saving), findsOneWidget);
    expect(_downloadEnabled(tester), isFalse);

    // A second tap on the disabled button changes nothing.
    await tester.tap(find.text(PdfStrings.saving), warnIfMissed: false);
    await tester.pump();

    repository.gate!.complete(_saved(1500000));
    await tester.pump();
    await tester.pump();

    expect(find.text(PdfStrings.savedNote(1500000)), findsOneWidget);
    expect(find.text(PdfStrings.downloaded), findsOneWidget);
    expect(_downloadEnabled(tester), isFalse);
    expect(repository.saveCalls, 1);
  });

  testWidgets('a full disk is explained and the download can be retried',
      (tester) async {
    final repository = FakePdfRepository()
      ..failNext = const PdfStorageFullException('x');
    await tester.pumpWidget(_host(repository));
    await tester.pump();

    await tester.tap(find.text(PdfStrings.download));
    await tester.pump();
    await tester.pump();

    expect(find.text(PdfStrings.storageFull), findsOneWidget);
    expect(find.text(PdfStrings.retry), findsOneWidget);
    expect(_downloadEnabled(tester), isTrue);

    await tester.tap(find.text(PdfStrings.retry));
    await tester.pump();
    await tester.pump();

    expect(find.text(PdfStrings.downloaded), findsOneWidget);
    expect(find.text(PdfStrings.storageFull), findsNothing);
    expect(repository.saveCalls, 2);
  });

  testWidgets('another failure shows its own message', (tester) async {
    final repository = FakePdfRepository()
      ..failNext = const PdfSaveException('x', 'boom');
    await tester.pumpWidget(_host(repository));
    await tester.pump();
    await tester.tap(find.text(PdfStrings.download));
    await tester.pump();
    await tester.pump();

    expect(find.text(PdfStrings.saveFailed), findsOneWidget);
    expect(find.text(PdfStrings.storageFull), findsNothing);
  });

  testWidgets('a saved file shows its size and can be removed',
      (tester) async {
    final repository = FakePdfRepository(saved: _saved(2048));
    await tester.pumpWidget(_host(repository));
    await tester.pump();
    await tester.pump();

    expect(find.text(PdfStrings.savedNote(2048)), findsOneWidget);
    expect(find.text(PdfStrings.downloaded), findsOneWidget);
    expect(_openEnabled(tester), isTrue);
    expect(_downloadEnabled(tester), isFalse);

    await tester.tap(find.byTooltip(PdfStrings.deleteTooltip));
    await tester.pump();
    await tester.pump();

    expect(repository.deleteCalls, 1);
    expect(find.text(PdfStrings.bundled), findsOneWidget);
    expect(find.text(PdfStrings.download), findsOneWidget);
    expect(find.byTooltip(PdfStrings.deleteTooltip), findsNothing);
  });

  testWidgets('a saved file stays readable when the bundle lacks it',
      (tester) async {
    final repository = FakePdfRepository(bundled: false, saved: _saved(4096));
    await tester.pumpWidget(_host(repository));
    await tester.pump();
    await tester.pump();

    expect(find.text(PdfStrings.unavailable), findsNothing);
    expect(find.text(PdfStrings.savedNote(4096)), findsOneWidget);
    expect(_openEnabled(tester), isTrue);
  });

  testWidgets('a download in progress when the screen opens is picked up',
      (tester) async {
    final repository = FakePdfRepository()..gate = Completer<SavedPdf>();
    // Another screen started this save earlier.
    unawaited(repository.save('x.pdf'));
    await tester.pumpWidget(_host(repository));
    await tester.pump();

    expect(find.text(PdfStrings.saving), findsOneWidget);
    repository.gate!.complete(_saved(2048));
    await tester.pump();
    await tester.pump();
    expect(find.text(PdfStrings.downloaded), findsOneWidget);
  });

  group('every state fits small screens and both themes', () {
    final cases = <String, FakePdfRepository Function()>{
      'unavailable': () => FakePdfRepository(bundled: false),
      'ready': FakePdfRepository.new,
      'saved': () => FakePdfRepository(saved: _saved(1500000)),
      'downloading': () => FakePdfRepository()..gate = Completer<SavedPdf>(),
      'failed': () => FakePdfRepository()
        ..failNext = const PdfStorageFullException('x'),
    };
    for (final entry in cases.entries) {
      for (final dark in const [false, true]) {
        testWidgets('${entry.key}, 320px, text x1.6, ${dark ? 'dark' : 'light'}',
            (tester) async {
          tester.view.physicalSize = const Size(320, 640);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final repository = entry.value();
          await tester.pumpWidget(_host(
            repository,
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            textScale: 1.6,
          ));
          await tester.pump();
          if (entry.key == 'downloading' || entry.key == 'failed') {
            await tester.tap(find.text(PdfStrings.download));
            await tester.pump();
            await tester.pump();
          }
          expect(tester.takeException(), isNull);
          if (entry.key == 'downloading') {
            repository.gate!.complete(_saved(1000));
            await tester.pump();
            await tester.pump();
          }
        });
      }
    }
  });
}
