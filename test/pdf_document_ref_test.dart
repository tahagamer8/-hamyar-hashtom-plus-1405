import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_document_ref.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_size.dart';

void main() {
  group('file names match tooling/generate_learning_pdfs.py exactly', () {
    test('per-subject files', () {
      expect(
        PdfDocumentRef.subject('math', PdfKind.notes).fileName,
        'Fahmino-math-Notes-FA.pdf',
      );
      expect(
        PdfDocumentRef.subject('math', PdfKind.questions).fileName,
        'Fahmino-math-Questions-FA.pdf',
      );
      expect(
        PdfDocumentRef.subject('art', PdfKind.firstTerm).fileName,
        'Fahmino-art-First-Term-FA.pdf',
      );
      expect(
        PdfDocumentRef.subject('english_workbook', PdfKind.secondTerm).fileName,
        'Fahmino-english_workbook-Second-Term-FA.pdf',
      );
      expect(
        PdfDocumentRef.subject('quran', PdfKind.gifted).fileName,
        'Fahmino-quran-Gifted-FA.pdf',
      );
    });

    test('combined files', () {
      expect(
        PdfKind.values
            .map((kind) => PdfDocumentRef.combined(kind).fileName)
            .toList(),
        [
          'Fahmino-Grade8-Notes-FA.pdf',
          'Fahmino-Grade8-Sample-Questions-FA.pdf',
          'Fahmino-Grade8-First-Term-Exam-FA.pdf',
          'Fahmino-Grade8-Second-Term-Exam-FA.pdf',
          'Fahmino-Grade8-Gifted-Questions-FA.pdf',
        ],
      );
    });

    test('thirteen subjects give exactly seventy distinct files', () {
      const ids = [
        'arabic', 'art', 'english', 'english_workbook', 'math', 'persian',
        'quran', 'religion', 'science', 'social', 'thinking', 'work', 'writing',
      ];
      final names = PdfDocumentRef.allFileNames(ids);
      expect(names, hasLength(70));
      expect(names.toSet(), hasLength(70));
      expect(names.every((name) => name.endsWith('-FA.pdf')), isTrue);
    });
  });

  test('the bundled location is derived from the file name', () {
    expect(
      PdfDocumentRef.subject('math', PdfKind.notes).assetPath,
      'assets/generated_pdfs/Fahmino-math-Notes-FA.pdf',
    );
  });

  test('sizes are shown in Persian digits and units', () {
    expect(formatPdfSize(500), '۵۰۰ بایت');
    expect(formatPdfSize(2048), '۲ کیلوبایت');
    expect(formatPdfSize(1572864), '۱٫۵ مگابایت');
  });
}
