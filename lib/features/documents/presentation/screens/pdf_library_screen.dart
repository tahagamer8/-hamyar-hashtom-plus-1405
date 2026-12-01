import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_colors.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/core/widgets/error_retry_view.dart';
import 'package:hamyar_hashtom_plus/core/widgets/icon_badge.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_document_ref.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_strings.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/providers/pdf_providers.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/widgets/learning_pdfs_card.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/widgets/pdf_document_tile.dart';
import 'package:hamyar_hashtom_plus/features/subjects/domain/entities/subject.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/providers/subjects_providers.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/utils/subject_style.dart';

/// Every PDF of the app in one place: the combined files, then the five
/// files of each subject, with what is available and what is saved.
class PdfLibraryScreen extends ConsumerStatefulWidget {
  const PdfLibraryScreen({super.key});

  @override
  ConsumerState<PdfLibraryScreen> createState() => _PdfLibraryScreenState();
}

class _PdfLibraryScreenState extends ConsumerState<PdfLibraryScreen> {
  Future<PdfScan>? _scan;
  List<String> _names = const [];
  int _generation = 0;

  void _refreshScan(PdfRepository repository) {
    if (!mounted) return;
    setState(() => _scan = repository.scan(_names));
  }

  Future<void> _deleteAll(PdfRepository repository) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(PdfStrings.deleteAllTitle),
        content: const Text(PdfStrings.deleteAllBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(PdfStrings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(PdfStrings.delete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await repository.deleteAllSaved(_names);
    if (!mounted) return;
    setState(() {
      // New keys make every open tile read its state again.
      _generation++;
      _scan = repository.scan(_names);
    });
  }

  @override
  Widget build(BuildContext context) {
    final repository = ref.watch(pdfRepositoryProvider);
    final subjects = ref.watch(subjectsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text(PdfStrings.libraryTitle)),
      body: subjects.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => ErrorRetryView(
          message: 'بارگذاری فهرست درس‌ها ناموفق بود.',
          onRetry: () => ref.invalidate(subjectsProvider),
        ),
        data: (items) {
          _names = PdfDocumentRef.allFileNames(items.map((s) => s.id));
          _scan ??= repository.scan(_names);
          return ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
                child: _SummaryCard(
                  scan: _scan!,
                  onDeleteAll: () => _deleteAll(repository),
                ),
              ),
              LearningPdfsCard(
                key: ValueKey('combined-$_generation'),
                repository: repository,
                showLibraryLink: false,
                onChanged: () => _refreshScan(repository),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text(
                  PdfStrings.libraryPerSubject,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final subject in items)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: _SubjectSection(
                    key: ValueKey('subject-${subject.id}-$_generation'),
                    subject: subject,
                    repository: repository,
                    onChanged: () => _refreshScan(repository),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.scan, required this.onDeleteAll});

  final Future<PdfScan> scan;
  final VoidCallback onDeleteAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FutureBuilder<PdfScan>(
          future: scan,
          builder: (context, snapshot) {
            final data = snapshot.data;
            if (data == null) {
              return const LinearProgressIndicator();
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.folder_copy_rounded,
                        color: theme.colorScheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        PdfStrings.libraryBundled(data.bundled, data.total),
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                  ],
                ),
                if (data.bundled == 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    PdfStrings.libraryNoneBundled,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.error),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  PdfStrings.librarySaved(data.saved, data.savedBytes),
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: data.saved == 0 ? null : onDeleteAll,
                  icon: const Icon(Icons.delete_sweep_outlined),
                  label: const Text(PdfStrings.deleteAll),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SubjectSection extends StatelessWidget {
  const _SubjectSection({
    super.key,
    required this.subject,
    required this.repository,
    required this.onChanged,
  });

  final Subject subject;
  final PdfRepository repository;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = styleForSubject(subject.id);
    return Material(
      color: AppColors.card(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withAlpha(90)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        leading: IconBadge(icon: style.icon, color: style.color, size: 40),
        title: Text(subject.title, style: theme.textTheme.titleSmall),
        children: [
          for (final kind in PdfKind.values)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(kind.label, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  PdfDocumentTile(
                    key: ValueKey('${subject.id}-${kind.name}'),
                    document: PdfDocumentRef.subject(subject.id, kind),
                    readerTitle: '${kind.label} ${subject.title}',
                    repository: repository,
                    onChanged: onChanged,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
