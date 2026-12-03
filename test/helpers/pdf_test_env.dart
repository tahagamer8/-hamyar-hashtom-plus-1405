import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';

const String testPdfName = 'Fahmino-math-Notes-FA.pdf';
const String testPdfAsset = 'assets/generated_pdfs/$testPdfName';

/// Smallest valid-looking PDF: header, [size] filler bytes, end marker.
Uint8List pdfBytes(int size) {
  final head = '%PDF-1.4\n'.codeUnits;
  final tail = '\n%%EOF\n'.codeUnits;
  return Uint8List.fromList([
    ...head,
    ...List<int>.filled(size, 0x20),
    ...tail,
  ]);
}

/// In-memory asset bundle. It also serves a real asset manifest listing its
/// files, exactly as the app bundle does.
class FakeAssetBundle extends CachingAssetBundle {
  FakeAssetBundle(this.files);

  final Map<String, Uint8List> files;

  /// How many PDFs were read, to prove a file is not copied twice.
  int loads = 0;

  @override
  Future<ByteData> load(String key) async {
    if (key == 'AssetManifest.bin') {
      return const StandardMessageCodec().encodeMessage(<String, Object?>{
        for (final name in files.keys) name: <Object?>[],
      })!;
    }
    final data = files[key];
    if (data == null) {
      throw FlutterError('Unable to load asset: $key');
    }
    loads++;
    return ByteData.sublistView(data);
  }
}

class PdfTestEnv {
  const PdfTestEnv(this.repository, this.bundle, this.root);

  final PdfRepository repository;
  final FakeAssetBundle bundle;

  /// Folder that holds the saved copies.
  final Directory root;
}

/// A repository on a fresh temporary folder, removed when the test ends.
Future<PdfTestEnv> createPdfEnv({Map<String, Uint8List>? assets}) async {
  final temp = await Directory.systemTemp.createTemp('fahmino_pdf_test');
  addTearDown(() async {
    if (temp.existsSync()) {
      await temp.delete(recursive: true);
    }
  });
  final root = Directory('${temp.path}/store');
  final bundle = FakeAssetBundle(
    assets ?? <String, Uint8List>{testPdfAsset: pdfBytes(200000)},
  );
  return PdfTestEnv(
    PdfRepository(bundle: bundle, rootDirectory: () async => root),
    bundle,
    root,
  );
}
