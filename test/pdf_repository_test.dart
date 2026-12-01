import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';

import 'helpers/pdf_test_env.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('reports unavailable, bundled and saved', () async {
    final empty = await createPdfEnv(assets: <String, Uint8List>{});
    expect(
      await empty.repository.availability(testPdfName),
      PdfAvailability.unavailable,
    );

    final env = await createPdfEnv();
    expect(await env.repository.isBundled(testPdfName), isTrue);
    expect(
      await env.repository.availability(testPdfName),
      PdfAvailability.bundled,
    );
    await env.repository.save(testPdfName);
    expect(
      await env.repository.availability(testPdfName),
      PdfAvailability.saved,
    );
  });

  test('availability follows the bundle, nothing is assumed', () async {
    final env = await createPdfEnv(assets: <String, Uint8List>{
      testPdfAsset: pdfBytes(100),
      'assets/other/readme.txt': Uint8List(4),
    });
    expect(await env.repository.bundledNames(), {testPdfName});
    expect(
      await env.repository.isBundled('Fahmino-art-Notes-FA.pdf'),
      isFalse,
    );
  });

  test('saves the exact bytes with growing progress and no partial file',
      () async {
    final env = await createPdfEnv();
    final progress = <double>[];
    final saved = await env.repository.save(
      testPdfName,
      onProgress: progress.add,
    );

    expect(
      await saved.file.readAsBytes(),
      orderedEquals(env.bundle.files[testPdfAsset]!),
    );
    expect(saved.bytes, env.bundle.files[testPdfAsset]!.length);
    expect(progress.length, greaterThan(1));
    expect(progress.last, 1.0);
    for (var i = 1; i < progress.length; i++) {
      expect(progress[i], greaterThanOrEqualTo(progress[i - 1]));
    }
    expect(File('${saved.file.path}.part').existsSync(), isFalse);
  });

  test('a file that is already saved is not copied again', () async {
    final env = await createPdfEnv();
    await env.repository.save(testPdfName);
    expect(env.bundle.loads, 1);

    final progress = <double>[];
    final again = await env.repository.save(
      testPdfName,
      onProgress: progress.add,
    );
    expect(env.bundle.loads, 1);
    expect(progress, [1.0]);
    expect(again.file.existsSync(), isTrue);
  });

  test('concurrent saves of one file share a single job', () async {
    final env = await createPdfEnv();
    final first = <double>[];
    final second = <double>[];
    final one = env.repository.save(testPdfName, onProgress: first.add);
    final two = env.repository.save(testPdfName, onProgress: second.add);
    expect(env.repository.isSaving(testPdfName), isTrue);

    final results = await Future.wait([one, two]);
    expect(env.bundle.loads, 1);
    expect(results[0].file.path, results[1].file.path);
    expect(first.last, 1.0);
    expect(second.last, 1.0);
    expect(env.repository.isSaving(testPdfName), isFalse);
  });

  test('a truncated saved file is discarded and never offered', () async {
    final env = await createPdfEnv();
    await env.root.create(recursive: true);
    final target = File('${env.root.path}/$testPdfName');
    // An interrupted copy: the header is there, the end marker is not.
    await target.writeAsBytes(env.bundle.files[testPdfAsset]!.sublist(0, 5000));

    expect(await env.repository.savedCopy(testPdfName), isNull);
    expect(target.existsSync(), isFalse);
    expect(
      await env.repository.availability(testPdfName),
      PdfAvailability.bundled,
    );
  });

  test('a file that is not a PDF is discarded', () async {
    final env = await createPdfEnv();
    await env.root.create(recursive: true);
    final target = File('${env.root.path}/$testPdfName');
    await target.writeAsString('this is plain text, not a pdf at all');

    expect(await env.repository.savedCopy(testPdfName), isNull);
    expect(target.existsSync(), isFalse);
  });

  test('a stale partial file never counts and is replaced by a good save',
      () async {
    final env = await createPdfEnv();
    await env.root.create(recursive: true);
    final part = File('${env.root.path}/$testPdfName.part');
    await part.writeAsString('left over from an interrupted save');

    expect(
      await env.repository.availability(testPdfName),
      PdfAvailability.bundled,
    );
    final saved = await env.repository.save(testPdfName);
    expect(part.existsSync(), isFalse);
    expect(await saved.file.length(), env.bundle.files[testPdfAsset]!.length);
  });

  test('a file missing from this build is reported and nothing is created',
      () async {
    final env = await createPdfEnv(assets: <String, Uint8List>{});
    await expectLater(
      env.repository.save(testPdfName),
      throwsA(isA<PdfUnavailableException>()),
    );
    expect(env.root.existsSync(), isFalse);
    expect(env.repository.isSaving(testPdfName), isFalse);
  });

  test('a source that is not a PDF is refused', () async {
    final env = await createPdfEnv(assets: <String, Uint8List>{
      testPdfAsset: Uint8List.fromList('definitely not a pdf file'.codeUnits),
    });
    await expectLater(
      env.repository.save(testPdfName),
      throwsA(isA<PdfSaveException>()),
    );
    expect(await env.repository.savedCopy(testPdfName), isNull);
  });

  test('storage that cannot be created is a save failure, not a crash',
      () async {
    final temp = await Directory.systemTemp.createTemp('fahmino_pdf_block');
    addTearDown(() async {
      if (temp.existsSync()) await temp.delete(recursive: true);
    });
    final blocker = File('${temp.path}/blocked');
    await blocker.writeAsString('a file where a folder is needed');
    final repository = PdfRepository(
      bundle: FakeAssetBundle(<String, Uint8List>{testPdfAsset: pdfBytes(1000)}),
      rootDirectory: () async => Directory('${blocker.path}/sub'),
    );

    await expectLater(
      repository.save(testPdfName),
      throwsA(isA<PdfSaveException>()),
    );
    expect(repository.isSaving(testPdfName), isFalse);
  });

  test('a full disk is told apart from other failures', () {
    expect(
      PdfRepository.mapStorageError(
        testPdfName,
        const FileSystemException(
          'writeFrom failed',
          '/store/a.pdf.part',
          OSError('No space left on device', 28),
        ),
      ),
      isA<PdfStorageFullException>(),
    );
    expect(
      PdfRepository.mapStorageError(
        testPdfName,
        const FileSystemException('disk full while writing'),
      ),
      isA<PdfStorageFullException>(),
    );
    expect(
      PdfRepository.mapStorageError(
        testPdfName,
        const FileSystemException(
          'Permission denied',
          '/store',
          OSError('Permission denied', 13),
        ),
      ),
      isA<PdfSaveException>(),
    );
  });

  test('deleting removes the copy and the bundled file takes over', () async {
    final env = await createPdfEnv();
    await env.repository.save(testPdfName);
    await env.repository.deleteSaved(testPdfName);

    expect(await env.repository.savedCopy(testPdfName), isNull);
    expect(
      await env.repository.availability(testPdfName),
      PdfAvailability.bundled,
    );
  });

  test('a file that is being saved is not deleted from under the save',
      () async {
    final env = await createPdfEnv();
    final pending = env.repository.save(testPdfName);
    await env.repository.deleteSaved(testPdfName);
    final saved = await pending;
    expect(saved.file.existsSync(), isTrue);
  });

  test('reads the saved copy first, even without the bundled file', () async {
    final env = await createPdfEnv();
    await env.repository.save(testPdfName);

    // A later build that no longer bundles the file, same storage.
    final offline = PdfRepository(
      bundle: FakeAssetBundle(<String, Uint8List>{}),
      rootDirectory: () async => env.root,
    );
    expect(await offline.isBundled(testPdfName), isFalse);
    expect(await offline.availability(testPdfName), PdfAvailability.saved);
    final source = await offline.readSource(testPdfName);
    expect(source, isNotNull);
    expect(source!.isFile, isTrue);
    expect(File(source.path).existsSync(), isTrue);
  });

  test('can be told to prefer the bundled file', () async {
    final env = await createPdfEnv();
    await env.repository.save(testPdfName);

    final source = await env.repository.readSource(
      testPdfName,
      preferAsset: true,
    );
    expect(source!.isFile, isFalse);
    expect(source.path, testPdfAsset);
  });

  test('has nothing to read when the file is neither bundled nor saved',
      () async {
    final env = await createPdfEnv(assets: <String, Uint8List>{});
    expect(await env.repository.readSource(testPdfName), isNull);
  });

  test('scan counts what is bundled and saved; delete all removes copies',
      () async {
    const science = 'Fahmino-science-Notes-FA.pdf';
    final env = await createPdfEnv(assets: <String, Uint8List>{
      testPdfAsset: pdfBytes(5000),
      'assets/generated_pdfs/$science': pdfBytes(5000),
    });
    await env.repository.save(testPdfName);
    final names = [testPdfName, science, 'Fahmino-art-Notes-FA.pdf'];

    final scan = await env.repository.scan(names);
    expect(scan.total, 3);
    expect(scan.bundled, 2);
    expect(scan.saved, 1);
    expect(scan.savedBytes, greaterThan(5000));

    expect(await env.repository.deleteAllSaved(names), 1);
    final after = await env.repository.scan(names);
    expect(after.saved, 0);
    expect(after.savedBytes, 0);
  });
}
