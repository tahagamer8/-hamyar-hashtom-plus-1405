import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'helpers/pdf_test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('delete all also removes leftovers of interrupted saves', () async {
    final env = await createPdfEnv();
    await env.root.create(recursive: true);
    final stale = File('${env.root.path}/$testPdfName.part');
    await stale.writeAsString('left over from an interrupted save');

    // No finished copy exists, only the leftover.
    expect(await env.repository.deleteAllSaved([testPdfName]), 0);
    expect(stale.existsSync(), isFalse);
  });

  test('delete all counts finished copies only and clears both kinds',
      () async {
    const science = 'Fahmino-science-Notes-FA.pdf';
    final env = await createPdfEnv(assets: {
      testPdfAsset: pdfBytes(5000),
      'assets/generated_pdfs/$science': pdfBytes(5000),
    });
    await env.repository.save(testPdfName);
    final stale = File('${env.root.path}/$science.part');
    await stale.writeAsString('left over');

    expect(await env.repository.deleteAllSaved([testPdfName, science]), 1);
    expect(await env.repository.savedCopy(testPdfName), isNull);
    expect(stale.existsSync(), isFalse);
  });
}
