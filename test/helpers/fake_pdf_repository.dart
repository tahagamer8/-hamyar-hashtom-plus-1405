import 'dart:async';
import 'dart:io';

import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';

/// A repository with no file system and no bundle, for widget tests.
///
/// It answers from fields and records the calls it receives.
class FakePdfRepository extends PdfRepository {
  FakePdfRepository({this.bundled = true, SavedPdf? saved}) : _saved = saved;

  bool bundled;
  SavedPdf? _saved;

  int saveCalls = 0;
  int deleteCalls = 0;
  int deleteAllCalls = 0;

  /// When set, a save waits for it to complete.
  Completer<SavedPdf>? gate;

  /// Thrown by the next save, then cleared.
  Object? failNext;

  bool _saving = false;

  bool get hasSaved => _saved != null;

  @override
  Future<bool> isBundled(String fileName) async => bundled;

  @override
  Future<SavedPdf?> savedCopy(String fileName) async => _saved;

  @override
  bool isSaving(String fileName) => _saving;

  @override
  Future<SavedPdf> save(
    String fileName, {
    void Function(double progress)? onProgress,
  }) async {
    saveCalls++;
    _saving = true;
    try {
      onProgress?.call(0.4);
      final failure = failNext;
      if (failure != null) {
        failNext = null;
        throw failure;
      }
      final result = gate != null
          ? await gate!.future
          : SavedPdf(File('/fake/$fileName'), 1500000);
      _saved = result;
      return result;
    } finally {
      _saving = false;
    }
  }

  @override
  Future<void> deleteSaved(String fileName) async {
    deleteCalls++;
    _saved = null;
  }

  @override
  Future<PdfScan> scan(List<String> fileNames) async => PdfScan(
        total: fileNames.length,
        bundled: bundled ? fileNames.length : 0,
        saved: _saved == null ? 0 : 1,
        savedBytes: _saved?.bytes ?? 0,
      );

  @override
  Future<int> deleteAllSaved(List<String> fileNames) async {
    deleteAllCalls++;
    final had = _saved != null;
    _saved = null;
    return had ? 1 : 0;
  }
}
