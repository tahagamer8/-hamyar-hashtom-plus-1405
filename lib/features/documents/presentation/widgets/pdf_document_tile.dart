import 'package:flutter/material.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_document_ref.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_strings.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/controllers/pdf_document_controller.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/screens/pdf_reader_screen.dart';

/// Status, progress and actions of one PDF: open it, save it, remove the
/// saved copy. It never offers an action the file cannot support.
class PdfDocumentTile extends StatefulWidget {
  const PdfDocumentTile({
    super.key,
    required this.document,
    required this.readerTitle,
    this.repository,
    this.onChanged,
  });

  final PdfDocumentRef document;
  final String readerTitle;

  /// Defaults to [PdfRepository.shared].
  final PdfRepository? repository;

  /// Called after a save or delete finished.
  final VoidCallback? onChanged;

  @override
  State<PdfDocumentTile> createState() => _PdfDocumentTileState();
}

class _PdfDocumentTileState extends State<PdfDocumentTile> {
  late PdfDocumentController _controller;

  PdfRepository get _repository => widget.repository ?? PdfRepository.shared;

  @override
  void initState() {
    super.initState();
    _controller = _createController();
  }

  PdfDocumentController _createController() {
    final controller = PdfDocumentController(
      _repository,
      widget.document,
      onSettled: widget.onChanged,
    );
    controller.refresh();
    return controller;
  }

  @override
  void didUpdateWidget(covariant PdfDocumentTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.document.fileName != widget.document.fileName ||
        oldWidget.repository != widget.repository) {
      _controller.dispose();
      _controller = _createController();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfReaderScreen(
          assetPath: widget.document.assetPath,
          title: widget.readerTitle,
          repository: widget.repository,
        ),
      ),
    );
    // The reader may have removed a damaged saved copy.
    if (mounted) _controller.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final controller = _controller;
        final canOpen = controller.phase != PdfPhase.unavailable &&
            controller.phase != PdfPhase.checking;
        const buttonPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 12);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatusLine(controller: controller),
            if (controller.phase == PdfPhase.downloading)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: controller.progress,
                    minHeight: 6,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      padding: buttonPadding,
                      minimumSize: const Size(0, 48),
                    ),
                    onPressed: canOpen ? _open : null,
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: const Text(PdfStrings.open),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _DownloadButton(
                    controller: controller,
                    padding: buttonPadding,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _DownloadButton extends StatelessWidget {
  const _DownloadButton({required this.controller, required this.padding});

  final PdfDocumentController controller;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final style = FilledButton.styleFrom(
      padding: padding,
      minimumSize: const Size(0, 48),
    );
    switch (controller.phase) {
      case PdfPhase.saved:
        return FilledButton.tonalIcon(
          style: style,
          onPressed: null,
          icon: const Icon(Icons.download_done_rounded),
          label: const Text(PdfStrings.downloaded),
        );
      case PdfPhase.downloading:
        return FilledButton.tonalIcon(
          style: style,
          onPressed: null,
          icon: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: controller.progress > 0 ? controller.progress : null,
            ),
          ),
          label: const Text(PdfStrings.saving),
        );
      case PdfPhase.failed:
        return FilledButton.tonalIcon(
          style: style,
          onPressed: controller.download,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text(PdfStrings.retry),
        );
      case PdfPhase.ready:
        return FilledButton.tonalIcon(
          style: style,
          onPressed: controller.download,
          icon: const Icon(Icons.download_rounded),
          label: const Text(PdfStrings.download),
        );
      case PdfPhase.checking:
      case PdfPhase.unavailable:
        return FilledButton.tonalIcon(
          style: style,
          onPressed: null,
          icon: const Icon(Icons.download_rounded),
          label: const Text(PdfStrings.download),
        );
    }
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.controller});

  final PdfDocumentController controller;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = colors.onSurfaceVariant;

    final Widget icon;
    final String text;
    Color color = muted;
    switch (controller.phase) {
      case PdfPhase.checking:
        icon = const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
        text = PdfStrings.checking;
      case PdfPhase.unavailable:
        color = colors.error;
        icon = Icon(Icons.error_outline_rounded, size: 18, color: color);
        text = PdfStrings.unavailable;
      case PdfPhase.ready:
        icon = Icon(Icons.offline_bolt_rounded, size: 18, color: colors.primary);
        text = PdfStrings.bundled;
      case PdfPhase.downloading:
        icon = Icon(Icons.downloading_rounded, size: 18, color: colors.primary);
        text = PdfStrings.savingProgress((controller.progress * 100).round());
      case PdfPhase.saved:
        icon = Icon(Icons.offline_pin_rounded, size: 18, color: colors.primary);
        text = PdfStrings.savedNote(controller.savedBytes ?? 0);
      case PdfPhase.failed:
        color = colors.error;
        icon = Icon(Icons.warning_amber_rounded, size: 18, color: color);
        text = (controller.failure ?? PdfFailure.saveFailed).message;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: icon),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(color: color),
          ),
        ),
        if (controller.phase == PdfPhase.saved)
          IconButton(
            tooltip: PdfStrings.deleteTooltip,
            visualDensity: VisualDensity.compact,
            onPressed: controller.deleteSaved,
            icon: const Icon(Icons.delete_outline_rounded, size: 20),
          ),
      ],
    );
  }
}
