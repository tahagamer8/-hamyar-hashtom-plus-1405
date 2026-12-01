import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_document_ref.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/providers/pdf_providers.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/widgets/pdf_document_tile.dart';
import 'package:hamyar_hashtom_plus/features/favorites/presentation/providers/favorites_provider.dart';

/// One subject PDF (notes, sample questions, a term exam or the reasoning
/// questions) with its favorite toggle and PDF status and actions.
class SubjectPdfCard extends ConsumerWidget {
  const SubjectPdfCard({
    super.key,
    required this.subjectId,
    required this.subjectTitle,
    this.questionsOnly = false,
    this.examType,
    this.repository,
  });

  final String subjectId;
  final String subjectTitle;
  final bool questionsOnly;

  /// One of firstTerm, secondTerm, or gifted; ignored for notes and the full bank.
  final String? examType;

  /// Overrides the repository of the provider scope (tests).
  final PdfRepository? repository;

  PdfKind get _kind {
    if (!questionsOnly) return PdfKind.notes;
    return switch (examType) {
      'firstTerm' => PdfKind.firstTerm,
      'secondTerm' => PdfKind.secondTerm,
      'gifted' => PdfKind.gifted,
      _ => PdfKind.questions,
    };
  }

  /// Same key format as before, so existing favorites keep working.
  String get _favoriteKey => 'pdf::$subjectId::${_kind.name}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isFavorite = ref.watch(favoritesProvider).contains(_favoriteKey);
    final repo = repository ?? ref.watch(pdfRepositoryProvider);
    final document = PdfDocumentRef.subject(subjectId, _kind);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.picture_as_pdf_rounded,
                    color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${document.label} PDF $subjectTitle',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                IconButton(
                  tooltip: isFavorite
                      ? 'حذف PDF از علاقه‌مندی‌ها'
                      : 'افزودن PDF به علاقه‌مندی‌ها',
                  onPressed: () =>
                      ref.read(favoritesProvider.notifier).toggle(_favoriteKey),
                  icon: Icon(
                    isFavorite
                        ? Icons.bookmark_added_rounded
                        : Icons.bookmark_add_outlined,
                    color: isFavorite ? theme.colorScheme.primary : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            PdfDocumentTile(
              key: ValueKey(document.fileName),
              document: document,
              readerTitle: '${document.label} $subjectTitle',
              repository: repo,
            ),
          ],
        ),
      ),
    );
  }
}
