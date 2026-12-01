import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_document_ref.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/controllers/pdf_document_controller.dart';

import 'helpers/pdf_test_env.dart';

class _CountingRepository extends PdfRepository {
  _CountingRepository({super.bundle, super.rootDirectory});

  int saveCalls = 0;

  @override
  Future<SavedPdf> save(
    String fileName, {
    void Function(double progress)? onProgress,
  }) {
    saveCalls++;
    return super.save(fileName, onProgress: onProgress);
  }
}

/// Fails the first saves with the given exceptions, then behaves normally.
class _FlakyRepository extends PdfRepository {
  _FlakyRepository({
    super.bundle,
    super.rootDirectory,
    this.failures = const [],
  });

  final List<Exception> failures;
  int saveCalls = 0;

  @override
  Future<SavedPdf> save(
    String fileName, {
    void Function(double progress)? onProgress,
  }) {
    saveCalls++;
    if (saveCalls <= failures.length) {
      return Future<SavedPdf>.error(failures[saveCalls - 1]);
    }
    return super.save(fileName, onProgress: onProgress);
  }
}

/// Claims the file is bundled although the bundle cannot load it.
class _PhantomRepository extends PdfRepository {
  _PhantomRepository({super.bundle, super.rootDirectory});

  @override
  Future<bool> isBundled(String fileName) async => true;
}

final _document = PdfDocumentRef.subject('math', PdfKind.notes);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('refresh reads unavailable, ready and saved from the repository',
      () async {
    final missing = await createPdfEnv(assets: {});
    final a = PdfDocumentController(missing.repository, _document);
    expect(a.phase, PdfPhase.checking);
    await a.refresh();
    expect(a.phase, PdfPhase.unavailable);

    final env = await createPdfEnv();
    final b = PdfDocumentController(env.repository, _document);
    await b.refresh();
    expect(b.phase, PdfPhase.ready);

    await env.repository.save(testPdfName);
    final c = PdfDocumentController(env.repository, _document);
    await c.refresh();
    expect(c.phase, PdfPhase.saved);
    expect(c.savedBytes, greaterThan(200000));
  });

  test('download shows progress, ends saved and reports once', () async {
    final env = await createPdfEnv();
    var settled = 0;
    final controller = PdfDocumentController(
      env.repository,
      _document,
      onSettled: () => settled++,
    );
    await controller.refresh();

    final seen = <(PdfPhase, double)>[];
    controller.addListener(() => seen.add((controller.phase, controller.progress)));
    await controller.download();

    expect(controller.phase, PdfPhase.saved);
    expect(seen.first.$1, PdfPhase.downloading);
    final downloading = seen.where((s) => s.$1 == PdfPhase.downloading);
    expect(downloading.length, greaterThan(1));
    expect(downloading.last.$2, 1.0);
    expect(seen.last.$1, PdfPhase.saved);
    expect(settled, 1);
  });

  test('repeated download requests save the file once', () async {
    final env = await createPdfEnv();
    final repository = _CountingRepository(
      bundle: env.bundle,
      rootDirectory: () async => env.root,
    );
    final controller = PdfDocumentController(repository, _document);
    await controller.refresh();

    await Future.wait([
      controller.download(),
      controller.download(),
      controller.download(),
    ]);
    await controller.download();

    expect(repository.saveCalls, 1);
    expect(env.bundle.loads, 1);
    expect(controller.phase, PdfPhase.saved);
  });

  test('a full disk fails clearly and a retry can succeed', () async {
    final env = await createPdfEnv();
    final repository = _FlakyRepository(
      bundle: env.bundle,
      rootDirectory: () async => env.root,
      failures: const [PdfStorageFullException('x')],
    );
    final controller = PdfDocumentController(repository, _document);
    await controller.refresh();

    await controller.download();
    expect(controller.phase, PdfPhase.failed);
    expect(controller.failure, PdfFailure.storageFull);
    expect(await env.repository.savedCopy(testPdfName), isNull);

    await controller.download();
    expect(controller.phase, PdfPhase.saved);
    expect(controller.failure, isNull);
    expect(repository.saveCalls, 2);
  });

  test('any other failure is reported as a failed save', () async {
    final env = await createPdfEnv();
    final repository = _FlakyRepository(
      bundle: env.bundle,
      rootDirectory: () async => env.root,
      failures: const [PdfSaveException('x', 'boom')],
    );
    final controller = PdfDocumentController(repository, _document);
    await controller.refresh();
    await controller.download();

    expect(controller.phase, PdfPhase.failed);
    expect(controller.failure, PdfFailure.saveFailed);
  });

  test('a file that vanished from the build becomes unavailable', () async {
    final env = await createPdfEnv(assets: {});
    final repository = _PhantomRepository(
      bundle: env.bundle,
      rootDirectory: () async => env.root,
    );
    final controller = PdfDocumentController(repository, _document);
    await controller.refresh();
    expect(controller.phase, PdfPhase.ready);

    await controller.download();
    expect(controller.phase, PdfPhase.unavailable);
  });

  test('deleting a saved copy goes back to ready', () async {
    final env = await createPdfEnv();
    final controller = PdfDocumentController(env.repository, _document);
    await controller.refresh();
    await controller.download();
    expect(controller.phase, PdfPhase.saved);

    await controller.deleteSaved();
    expect(controller.phase, PdfPhase.ready);
    expect(await env.repository.savedCopy(testPdfName), isNull);
  });

  test('leaving the screen mid-download still completes the save', () async {
    final env = await createPdfEnv();
    final controller = PdfDocumentController(env.repository, _document);
    await controller.refresh();

    final pending = controller.download();
    controller.dispose();
    await pending;

    final saved = await env.repository.savedCopy(testPdfName);
    expect(saved, isNotNull);
    expect(File(saved!.file.path).existsSync(), isTrue);
  });

  test('a screen opened during a save reattaches to it', () async {
    final env = await createPdfEnv();
    final job = env.repository.save(testPdfName);

    final controller = PdfDocumentController(env.repository, _document);
    final refreshing = controller.refresh();
    expect(controller.phase, PdfPhase.downloading);

    await job;
    await refreshing;
    await pumpEventQueue();
    expect(controller.phase, PdfPhase.saved);
    expect(env.bundle.loads, 1);
  });
}
