import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Where a document can currently be read from.
enum PdfAvailability { unavailable, bundled, saved }

/// A complete copy of a PDF kept in the app's own storage.
class SavedPdf {
  const SavedPdf(this.file, this.bytes);

  final File file;
  final int bytes;
}

/// Source a reader should open.
class PdfReadSource {
  const PdfReadSource.file(this.path) : isFile = true;
  const PdfReadSource.asset(this.path) : isFile = false;

  final String path;
  final bool isFile;
}

/// Totals shown by the PDF library.
class PdfScan {
  const PdfScan({
    required this.total,
    required this.bundled,
    required this.saved,
    required this.savedBytes,
  });

  final int total;
  final int bundled;
  final int saved;
  final int savedBytes;
}

/// The file is not bundled with this build of the app.
class PdfUnavailableException implements Exception {
  const PdfUnavailableException(this.fileName);

  final String fileName;

  @override
  String toString() => 'PdfUnavailableException($fileName)';
}

/// The device has no room left for the file.
class PdfStorageFullException implements Exception {
  const PdfStorageFullException(this.fileName);

  final String fileName;

  @override
  String toString() => 'PdfStorageFullException($fileName)';
}

/// Saving failed for any other reason; no partial file is left behind.
class PdfSaveException implements Exception {
  const PdfSaveException(this.fileName, [this.cause]);

  final String fileName;
  final Object? cause;

  @override
  String toString() => 'PdfSaveException($fileName, $cause)';
}

class _SaveJob {
  final List<void Function(double)> listeners = [];
  double progress = 0;
  late Future<SavedPdf> future;

  void emit(double value) {
    progress = value;
    for (final listener in List.of(listeners)) {
      listener(value);
    }
  }
}

/// Reads, saves and deletes the generated learning PDFs.
///
/// Every PDF is generated at build time and bundled as an asset, so a build
/// can lack some or all of them. Availability is therefore always read from
/// the asset manifest and never assumed. A saved copy is a complete file in
/// the app's storage; it is written to a temporary file, checked and renamed,
/// so an interrupted save can never be mistaken for a finished one.
class PdfRepository {
  PdfRepository({
    AssetBundle? bundle,
    Future<Directory> Function()? rootDirectory,
  })  : _bundle = bundle ?? rootBundle,
        _rootDirectory = rootDirectory ?? _defaultRoot;

  /// The instance the app uses.
  static final PdfRepository shared = PdfRepository();

  static const String assetPrefix = 'assets/generated_pdfs/';
  static const String folderName = 'Fahmino-PDFs';
  static const int _chunkSize = 64 * 1024;
  static const Set<int> _diskFullCodes = {28, 39, 112};

  final AssetBundle _bundle;
  final Future<Directory> Function() _rootDirectory;
  Set<String>? _bundledNames;
  final Map<String, _SaveJob> _jobs = {};

  static Future<Directory> _defaultRoot() async {
    final root = await getApplicationDocumentsDirectory();
    return Directory('${root.path}/$folderName');
  }

  /// Names of the PDFs bundled with this build.
  Future<Set<String>> bundledNames() async {
    final cached = _bundledNames;
    if (cached != null) return cached;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      final names = <String>{
        for (final asset in manifest.listAssets())
          if (asset.startsWith(assetPrefix) && asset.endsWith('.pdf'))
            asset.substring(assetPrefix.length),
      };
      _bundledNames = names;
      return names;
    } catch (_) {
      // Not cached: a later call may succeed.
      return <String>{};
    }
  }

  Future<bool> isBundled(String fileName) async =>
      (await bundledNames()).contains(fileName);

  Future<File> _fileFor(String fileName) async {
    final directory = await _rootDirectory();
    return File('${directory.path}/$fileName');
  }

  /// The saved copy of [fileName], or null when there is none.
  ///
  /// A file that is truncated or is not a PDF is deleted and reported as
  /// missing, so it is never offered for reading.
  Future<SavedPdf?> savedCopy(String fileName) async {
    try {
      final file = await _fileFor(fileName);
      if (!await file.exists()) return null;
      if (await _looksComplete(file)) {
        return SavedPdf(file, await file.length());
      }
      await _deleteQuietly(file);
      return null;
    } catch (_) {
      // Storage is unavailable; behave as if nothing was saved.
      return null;
    }
  }

  /// A PDF starts with %PDF- and ends with %%EOF, so a cut-off file fails.
  Future<bool> _looksComplete(File file) async {
    final length = await file.length();
    if (length < 16) return false;
    final handle = await file.open();
    try {
      final head = await handle.read(5);
      if (String.fromCharCodes(head) != '%PDF-') return false;
      final tailStart = length > 1024 ? length - 1024 : 0;
      await handle.setPosition(tailStart);
      final tail = await handle.read(length - tailStart);
      return String.fromCharCodes(tail).contains('%%EOF');
    } finally {
      await handle.close();
    }
  }

  Future<PdfAvailability> availability(String fileName) async {
    if (await savedCopy(fileName) != null) return PdfAvailability.saved;
    return await isBundled(fileName)
        ? PdfAvailability.bundled
        : PdfAvailability.unavailable;
  }

  /// Whether a save of [fileName] is running right now.
  bool isSaving(String fileName) => _jobs.containsKey(fileName);

  /// Saves [fileName] to the app's storage.
  ///
  /// A complete saved copy is reused, so the file is never copied twice, and
  /// concurrent calls for the same file share a single job.
  Future<SavedPdf> save(
    String fileName, {
    void Function(double progress)? onProgress,
  }) {
    final running = _jobs[fileName];
    if (running != null) {
      if (onProgress != null) {
        running.listeners.add(onProgress);
        onProgress(running.progress);
      }
      return running.future;
    }
    final job = _SaveJob();
    if (onProgress != null) job.listeners.add(onProgress);
    _jobs[fileName] = job;
    job.future = _save(fileName, job).whenComplete(() => _jobs.remove(fileName));
    return job.future;
  }

  Future<SavedPdf> _save(String fileName, _SaveJob job) async {
    final existing = await savedCopy(fileName);
    if (existing != null) {
      job.emit(1);
      return existing;
    }

    final ByteData data;
    try {
      data = await _bundle.load('$assetPrefix$fileName');
    } on FlutterError {
      throw PdfUnavailableException(fileName);
    } catch (error) {
      throw PdfSaveException(fileName, error);
    }
    final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    if (bytes.length < 16 ||
        String.fromCharCodes(bytes.sublist(0, 5)) != '%PDF-') {
      throw PdfSaveException(fileName, 'The bundled file is not a PDF.');
    }

    final File target;
    final File part;
    try {
      final directory = await _rootDirectory();
      if (!await directory.exists()) {
        await directory.create(recursive: true);
      }
      target = File('${directory.path}/$fileName');
      part = File('${target.path}.part');
    } on FileSystemException catch (error) {
      throw mapStorageError(fileName, error);
    } catch (error) {
      throw PdfSaveException(fileName, error);
    }

    RandomAccessFile? out;
    try {
      // Opening for write also discards a stale part left by an earlier try.
      out = await part.open(mode: FileMode.write);
      var written = 0;
      while (written < bytes.length) {
        final end = min(written + _chunkSize, bytes.length);
        await out.writeFrom(bytes, written, end);
        written = end;
        job.emit(written / bytes.length);
      }
      await out.flush();
      await out.close();
      out = null;
      if (await part.length() != bytes.length) {
        throw const FileSystemException('Saved size differs from the source.');
      }
      // Publishing is one rename: the saved name never holds partial data.
      await part.rename(target.path);
      job.emit(1);
      return SavedPdf(target, bytes.length);
    } on FileSystemException catch (error) {
      await _abandon(out, part);
      throw mapStorageError(fileName, error);
    } catch (error) {
      await _abandon(out, part);
      throw PdfSaveException(fileName, error);
    }
  }

  /// Maps a file system error to the exception the UI understands.
  @visibleForTesting
  static Exception mapStorageError(String fileName, FileSystemException error) {
    final code = error.osError?.errorCode;
    final text = '${error.message} ${error.osError?.message ?? ''}'.toLowerCase();
    if (_diskFullCodes.contains(code) ||
        text.contains('no space') ||
        text.contains('disk full')) {
      return PdfStorageFullException(fileName);
    }
    return PdfSaveException(fileName, error);
  }

  Future<void> _abandon(RandomAccessFile? handle, File part) async {
    try {
      await handle?.close();
    } catch (_) {
      // Closing a broken handle may fail; the part is deleted next.
    }
    await _deleteQuietly(part);
  }

  Future<void> _deleteQuietly(File file) async {
    try {
      if (await file.exists()) await file.delete();
    } catch (_) {
      // Nothing more can be done for an undeletable file.
    }
  }

  /// Deletes the saved copy (and any partial file) of [fileName]. A file that
  /// is being saved right now is left alone.
  Future<void> deleteSaved(String fileName) async {
    if (isSaving(fileName)) return;
    try {
      final file = await _fileFor(fileName);
      await _deleteQuietly(file);
      await _deleteQuietly(File('${file.path}.part'));
    } catch (_) {
      // Storage unavailable: there is nothing saved to delete.
    }
  }

  /// What to open for [fileName]: the saved copy first, so it also works when
  /// the bundled file is absent, otherwise the bundled file.
  Future<PdfReadSource?> readSource(
    String fileName, {
    bool preferAsset = false,
  }) async {
    if (!preferAsset) {
      final saved = await savedCopy(fileName);
      if (saved != null) return PdfReadSource.file(saved.file.path);
    }
    if (await isBundled(fileName)) {
      return PdfReadSource.asset('$assetPrefix$fileName');
    }
    return null;
  }

  /// Counts for the PDF library.
  Future<PdfScan> scan(List<String> fileNames) async {
    final names = await bundledNames();
    var bundled = 0;
    var saved = 0;
    var bytes = 0;
    for (final name in fileNames) {
      if (names.contains(name)) bundled++;
      final copy = await savedCopy(name);
      if (copy != null) {
        saved++;
        bytes += copy.bytes;
      }
    }
    return PdfScan(
      total: fileNames.length,
      bundled: bundled,
      saved: saved,
      savedBytes: bytes,
    );
  }

  /// Deletes every saved copy in [fileNames] and any leftover of an
  /// interrupted save; returns how many saved copies were removed.
  Future<int> deleteAllSaved(List<String> fileNames) async {
    var removed = 0;
    for (final name in fileNames) {
      final hadCopy = await savedCopy(name) != null;
      // Also clears a partial file when there is no finished copy.
      await deleteSaved(name);
      if (hadCopy) removed++;
    }
    return removed;
  }
}
