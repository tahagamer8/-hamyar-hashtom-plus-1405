import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hamyar_hashtom_plus/core/router/app_routes.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_document_ref.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_strings.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/widgets/pdf_document_tile.dart';

/// The combined PDFs for all subjects, with status and actions per file.
///
/// It needs no provider scope: it uses [PdfRepository.shared] unless a
/// repository is passed in.
///
/// Inside a scrolling page the card takes the height of its content. Placed
/// directly in a parent of fixed height it scrolls instead of overflowing.
class LearningPdfsCard extends StatelessWidget {
  const LearningPdfsCard({
    super.key,
    this.repository,
    this.onChanged,
    this.showLibraryLink = true,
  });

  final PdfRepository? repository;
  final VoidCallback? onChanged;

  /// The library screen hides the link to itself.
  final bool showLibraryLink;

  List<({PdfDocumentRef document, IconData icon})> _documents() => [
        (
          document: PdfDocumentRef.combined(
            PdfKind.notes,
            label: 'جزوهٔ همهٔ درس‌ها',
          ),
          icon: Icons.menu_book_rounded,
        ),
        (
          document: PdfDocumentRef.combined(
            PdfKind.questions,
            label: 'بانک پرسش فصل‌به‌فصل',
          ),
          icon: Icons.assignment_rounded,
        ),
        (
          document: PdfDocumentRef.combined(
            PdfKind.firstTerm,
            label: 'آزمون‌های نوبت اول',
          ),
          icon: Icons.looks_one_rounded,
        ),
        (
          document: PdfDocumentRef.combined(
            PdfKind.secondTerm,
            label: 'آزمون‌های نوبت دوم',
          ),
          icon: Icons.looks_two_rounded,
        ),
        (
          document: PdfDocumentRef.combined(
            PdfKind.gifted,
            label: 'پرسش‌های استدلالی آمادگی سمپاد',
          ),
          icon: Icons.psychology_alt_rounded,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final card = Card(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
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
                    'مرکز فایل‌های PDF پایه هشتم',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'جزوه، بانک پرسش‌ها، آزمون‌های دو نوبت و پرسش‌های استدلالی؛ همه داخل برنامه و بدون اینترنت.',
              style: theme.textTheme.bodySmall,
            ),
            for (final entry in _documents()) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(entry.icon, size: 20, color: theme.colorScheme.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.document.label,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              PdfDocumentTile(
                key: ValueKey(entry.document.fileName),
                document: entry.document,
                readerTitle: entry.document.label,
                repository: repository,
                onChanged: onChanged,
              ),
            ],
            if (showLibraryLink) ...[
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: () => context.push(AppRoutes.pdfLibrary),
                icon: const Icon(Icons.folder_open_rounded),
                label: const Text(PdfStrings.libraryLink),
              ),
            ],
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => constraints.hasBoundedHeight
          ? SingleChildScrollView(child: card)
          : card,
    );
  }
}
