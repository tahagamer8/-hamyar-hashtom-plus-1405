/// The five kinds of PDF the generator produces for every subject. The same
/// five kinds also exist once as a combined file for all subjects.
///
/// File names mirror tooling/generate_learning_pdfs.py exactly.
enum PdfKind {
  notes('جزوه', 'Notes', 'Notes'),
  questions('نمونه‌سؤال فصل‌به‌فصل', 'Questions', 'Sample-Questions'),
  firstTerm('آزمون نوبت اول', 'First-Term', 'First-Term-Exam'),
  secondTerm('آزمون نوبت دوم', 'Second-Term', 'Second-Term-Exam'),
  gifted('پرسش‌های استدلالی سمپاد', 'Gifted', 'Gifted-Questions');

  const PdfKind(this.label, this.subjectSuffix, this.combinedSuffix);

  /// Persian name of the document kind.
  final String label;

  /// File name part of the per-subject file.
  final String subjectSuffix;

  /// File name part of the combined file for all subjects.
  final String combinedSuffix;
}

/// Identifies one generated PDF.
class PdfDocumentRef {
  const PdfDocumentRef({required this.fileName, required this.label});

  factory PdfDocumentRef.subject(String subjectId, PdfKind kind) =>
      PdfDocumentRef(
        fileName: 'Fahmino-$subjectId-${kind.subjectSuffix}-FA.pdf',
        label: kind.label,
      );

  factory PdfDocumentRef.combined(PdfKind kind, {String? label}) =>
      PdfDocumentRef(
        fileName: 'Fahmino-Grade8-${kind.combinedSuffix}-FA.pdf',
        label: label ?? kind.label,
      );

  final String fileName;
  final String label;

  /// Where the file lives when it is bundled with the app.
  String get assetPath => 'assets/generated_pdfs/$fileName';

  /// Every file name the generator is expected to produce for [subjectIds]:
  /// five combined files plus five per subject.
  static List<String> allFileNames(Iterable<String> subjectIds) => [
        for (final kind in PdfKind.values)
          PdfDocumentRef.combined(kind).fileName,
        for (final id in subjectIds)
          for (final kind in PdfKind.values)
            PdfDocumentRef.subject(id, kind).fileName,
      ];
}
