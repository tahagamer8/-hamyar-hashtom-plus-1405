import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_strings.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/widgets/learning_pdfs_card.dart';

import 'helpers/fake_pdf_repository.dart';

void main() {
  testWidgets('the card in a fixed-height parent scrolls instead of overflowing',
      (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LearningPdfsCard(repository: FakePdfRepository()),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text(PdfStrings.open), findsNWidgets(5));
    expect(find.text(PdfStrings.download), findsNWidgets(5));
  });

  testWidgets('the card in a scrolling page takes its natural height',
      (tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LearningPdfsCard(repository: FakePdfRepository()),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    // One scroll view only: the card did not add a nested one.
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });

  testWidgets('the home card links to the library, the library card does not',
      (tester) async {
    tester.view.physicalSize = const Size(400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                LearningPdfsCard(repository: FakePdfRepository()),
                LearningPdfsCard(
                  repository: FakePdfRepository(),
                  showLibraryLink: false,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text(PdfStrings.libraryLink), findsOneWidget);
  });
}
