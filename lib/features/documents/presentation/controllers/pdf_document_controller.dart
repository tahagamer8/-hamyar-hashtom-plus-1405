import 'package:flutter/foundation.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_document_ref.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_strings.dart';

enum PdfPhase { checking, unavailable, ready, downloading, saved, failed }

enum PdfFailure { storageFull, saveFailed }

extension PdfFailureText on PdfFailure {
  String get message => switch (this) {
        PdfFailure.storageFull => PdfStrings.storageFull,
        PdfFailure.saveFailed => PdfStrings.saveFailed,
      };
}

/// State of one PDF: whether it can be read, is being saved or is saved.
class PdfDocumentController extends ChangeNotifier {
  PdfDocumentController(this.repository, this.document, {this.onSettled});

  final PdfRepository repository;
  final PdfDocumentRef document;

  /// Called after a save or a delete finished, so a parent can refresh totals.
  final VoidCallback? onSettled;

  PdfPhase phase = PdfPhase.checking;
  double progress = 0;
  PdfFailure? failure;
  int? savedBytes;

  bool _disposed = false;
  bool _busy = false;

  /// Reads the current state from storage and the bundle.
  Future<void> refresh() async {
    if (repository.isSaving(document.fileName)) {
      // Reattach to a save that started before this screen was opened.
      await _runSave();
      return;
    }
    final saved = await repository.savedCopy(document.fileName);
    final bundled =
        saved == null && await repository.isBundled(document.fileName);
    if (_disposed) return;
    failure = null;
    progress = 0;
    if (saved != null) {
      savedBytes = saved.bytes;
      phase = PdfPhase.saved;
    } else if (bundled) {
      phase = PdfPhase.ready;
    } else {
      phase = PdfPhase.unavailable;
    }
    _notify();
  }

  /// Saves the document. Ignored while checking, while saving, when the file
  /// is already saved and when it does not exist in this build.
  Future<void> download() async {
    if (_busy) return;
    if (phase != PdfPhase.ready && phase != PdfPhase.failed) return;
    await _runSave();
  }

  Future<void> _runSave() async {
    if (_busy) return;
    _busy = true;
    phase = PdfPhase.downloading;
    progress = 0;
    failure = null;
    _notify();
    try {
      final result = await repository.save(
        document.fileName,
        onProgress: (value) {
          progress = value;
          _notify();
        },
      );
      savedBytes = result.bytes;
      phase = PdfPhase.saved;
    } on PdfUnavailableException {
      phase = PdfPhase.unavailable;
    } on PdfStorageFullException {
      phase = PdfPhase.failed;
      failure = PdfFailure.storageFull;
    } catch (_) {
      phase = PdfPhase.failed;
      failure = PdfFailure.saveFailed;
    } finally {
      _busy = false;
    }
    _notify();
    onSettled?.call();
  }

  /// Removes the saved copy; the bundled file, if any, stays readable.
  Future<void> deleteSaved() async {
    if (phase != PdfPhase.saved || _busy) return;
    await repository.deleteSaved(document.fileName);
    await refresh();
    onSettled?.call();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
