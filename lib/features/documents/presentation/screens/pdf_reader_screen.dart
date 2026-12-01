import 'package:flutter/material.dart';
import 'package:pdfx/pdfx.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_strings.dart';

enum _ReaderPhase { resolving, unavailable, viewing }

/// In-app PDF reader.
///
/// It opens the saved copy when there is one, so it also works when the
/// bundled file is absent, and otherwise the bundled file. A file that is in
/// neither place gets an explanation instead of an empty or broken viewer.
class PdfReaderScreen extends StatefulWidget {
  const PdfReaderScreen({
    super.key,
    required this.assetPath,
    required this.title,
    this.repository,
  });

  /// Bundled location of the file; its last segment is the file name.
  final String assetPath;
  final String title;

  /// Defaults to [PdfRepository.shared].
  final PdfRepository? repository;

  @override
  State<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

class _PdfReaderScreenState extends State<PdfReaderScreen> {
  PdfControllerPinch? _controller;
  PdfReadSource? _source;
  _ReaderPhase _phase = _ReaderPhase.resolving;

  PdfRepository get _repository => widget.repository ?? PdfRepository.shared;
  String get _fileName => widget.assetPath.split('/').last;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _resolve({bool preferAsset = false}) async {
    if (mounted) setState(() => _phase = _ReaderPhase.resolving);
    final source =
        await _repository.readSource(_fileName, preferAsset: preferAsset);
    if (!mounted) return;
    if (source == null) {
      setState(() => _phase = _ReaderPhase.unavailable);
      return;
    }
    final previous = _controller;
    final controller = PdfControllerPinch(
      document: source.isFile
          ? PdfDocument.openFile(source.path)
          : PdfDocument.openAsset(source.path),
    );
    setState(() {
      _controller = controller;
      _source = source;
      _phase = _ReaderPhase.viewing;
    });
    // The old viewer is gone after this frame; only then free its controller.
    WidgetsBinding.instance.addPostFrameCallback((_) => previous?.dispose());
  }

  /// Retry after a failure. A saved copy that cannot be opened is damaged:
  /// it is deleted and the bundled file is used instead.
  Future<void> _retry() async {
    final source = _source;
    if (source != null && source.isFile) {
      await _repository.deleteSaved(_fileName);
      await _resolve(preferAsset: true);
    } else {
      await _resolve();
    }
  }

  void _previousPage() {
    final controller = _controller;
    if (controller == null || controller.page <= 1) return;
    controller.previousPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _nextPage() {
    final controller = _controller;
    final pagesCount = controller?.pagesCount;
    if (controller == null ||
        pagesCount == null ||
        controller.page >= pagesCount) {
      return;
    }
    controller.nextPage(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = _controller;
    final viewing = _phase == _ReaderPhase.viewing && controller != null;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          if (viewing)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 16),
              child: Center(
                child: PdfPageNumber(
                  controller: controller,
                  builder: (_, page, loadingState, pagesCount) => Text(
                    '$page / ${pagesCount ?? '…'}',
                    style: theme.textTheme.labelLarge,
                  ),
                ),
              ),
            ),
        ],
        bottom: viewing
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: PdfPageNumber(
                  controller: controller,
                  builder: (_, page, loadingState, pagesCount) =>
                      LinearProgressIndicator(
                    minHeight: 3,
                    value: pagesCount == null || pagesCount == 0
                        ? null
                        : (page / pagesCount).clamp(0.0, 1.0),
                  ),
                ),
              )
            : null,
      ),
      body: switch (_phase) {
        _ReaderPhase.resolving =>
          const Center(child: CircularProgressIndicator()),
        _ReaderPhase.unavailable => _Unavailable(theme: theme),
        _ReaderPhase.viewing => _buildViewer(theme, controller!),
      },
    );
  }

  Widget _buildViewer(ThemeData theme, PdfControllerPinch controller) {
    return Column(
      children: [
        Expanded(
          child: PdfViewPinch(
            controller: controller,
            builders: PdfViewPinchBuilders<DefaultBuilderOptions>(
              options: const DefaultBuilderOptions(),
              documentLoaderBuilder: (_) => const Center(
                child: CircularProgressIndicator(),
              ),
              pageLoaderBuilder: (_) => const Center(
                child: CircularProgressIndicator(),
              ),
              errorBuilder: (_, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.picture_as_pdf_outlined,
                        size: 48,
                        color: theme.colorScheme.error,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        PdfStrings.readerOpenFailed,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        PdfStrings.readerOpenFailedHint,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonal(
                        onPressed: _retry,
                        child: const Text(PdfStrings.retry),
                      ),
                    ],
                  ),
                ),
              ),
              builder: _buildDocument,
            ),
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _previousPage,
                    icon: const Icon(Icons.chevron_right_rounded),
                    label: const Text('صفحهٔ قبل'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _nextPage,
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: const Text('صفحهٔ بعد'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static Widget _buildDocument(
    BuildContext context,
    PdfViewPinchBuilders builders,
    PdfLoadingState state,
    WidgetBuilder loadedBuilder,
    PdfDocument? document,
    Exception? loadingError,
  ) {
    switch (state) {
      case PdfLoadingState.loading:
        return builders.documentLoaderBuilder?.call(context) ??
            const Center(child: CircularProgressIndicator());
      case PdfLoadingState.error:
        return builders.errorBuilder?.call(
              context,
              loadingError ?? Exception('PDF loading failed'),
            ) ??
            const Center(child: Text(PdfStrings.readerOpenFailed));
      case PdfLoadingState.success:
        return loadedBuilder(context);
    }
  }
}

class _Unavailable extends StatelessWidget {
  const _Unavailable({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.picture_as_pdf_outlined,
              size: 48,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 12),
            const Text(
              PdfStrings.readerUnavailable,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              PdfStrings.readerUnavailableHint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: const Text(PdfStrings.back),
            ),
          ],
        ),
      ),
    );
  }
}
