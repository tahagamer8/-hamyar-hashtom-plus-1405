import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hamyar_hashtom_plus/core/router/app_routes.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/core/widgets/error_retry_view.dart';
import 'package:hamyar_hashtom_plus/core/widgets/icon_badge.dart';
import 'package:hamyar_hashtom_plus/features/favorites/presentation/providers/favorites_provider.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/screens/pdf_reader_screen.dart';
import 'package:hamyar_hashtom_plus/features/subjects/presentation/utils/subject_style.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  Future<Map<String, dynamic>>? _catalogFuture;
  Map<String, dynamic> _legacyCatalog = {};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _catalogFuture ??= _loadCatalog(DefaultAssetBundle.of(context));
  }

  Future<Map<String, dynamic>> _loadCatalog(AssetBundle bundle) async {
    final raw = await bundle.loadString('assets/content/catalog_fa.json');
    final catalog = jsonDecode(raw) as Map<String, dynamic>;
    _legacyCatalog = Map<String, dynamic>.from(catalog);

    for (final id in catalog.keys.toList()) {
      try {
        final packRaw = await bundle.loadString('assets/content/subjects/$id.json');
        final pack = jsonDecode(packRaw);
        if (pack is Map<String, dynamic> &&
            pack['subjectId'] == id &&
            pack['title'] is String &&
            pack['chapters'] is List &&
            (pack['chapters'] as List).isNotEmpty) {
          catalog[id] = pack;
        }
      } on FlutterError {
        // Keep the legacy catalog entry for older subject packs.
      } on FormatException {
        // Keep the legacy catalog entry when an optional pack is malformed.
      } on TypeError {
        // Ignore invalid pack shapes and keep the legacy entry.
      }
    }
    return catalog;
  }

  @override
  Widget build(BuildContext context) {
    final favorites = ref.watch(favoritesProvider);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('علاقه‌مندی‌ها')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _catalogFuture,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return ErrorRetryView(
              message: 'بارگذاری علاقه‌مندی‌ها ناموفق بود.',
              onRetry: () => setState(() {
                _catalogFuture = _loadCatalog(DefaultAssetBundle.of(context));
              }),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final catalog = snapshot.data!;
          final entries = <
              ({
                String subjectId,
                String subjectTitle,
                String title,
                String destination,
                String favoriteKey,
                String? pdfAssetPath,
                bool isPdf,
              })>[];

          for (final key in favorites) {
            final parts = key.split('::');

            // New document favorites: pdf::<subjectId>::<notes|questions>.
            if (parts.length == 3 && parts[0] == 'pdf') {
              final subjectId = parts[1];
              final kind = parts[2];
              const titles = {
                'notes': 'جزوه PDF',
                'questions': 'نمونه‌سؤال فصل‌به‌فصل PDF',
                'firstTerm': 'آزمون نوبت اول PDF',
                'secondTerm': 'آزمون نوبت دوم PDF',
                'gifted': 'پرسش‌های استدلالی سمپاد PDF',
              };
              final title = titles[kind];
              if (title == null) continue;
              final subject = catalog[subjectId] as Map<String, dynamic>?;
              if (subject == null) continue;
              final featureId = kind == 'notes' ? 'notes' : 'sampleExams';
              const fileSuffixes = {
                'notes': 'Notes',
                'questions': 'Questions',
                'firstTerm': 'First-Term',
                'secondTerm': 'Second-Term',
                'gifted': 'Gifted',
              };
              entries.add((
                subjectId: subjectId,
                subjectTitle: subject['title'] as String? ?? subjectId,
                title: title,
                destination: '${AppRoutes.subjectDetail(subjectId)}/$featureId',
                favoriteKey: key,
                pdfAssetPath:
                    'assets/generated_pdfs/Fahmino-$subjectId-${fileSuffixes[kind]}-FA.pdf',
                isPdf: true,
              ));
              continue;
            }

            // Existing chapter favorites keep their original key format.
            if (parts.length != 2) continue;
            final subjectId = parts.first;
            final title = parts.last;
            final subject = catalog[subjectId] as Map<String, dynamic>?;
            if (subject == null) continue;
            final chapters = subject['chapters'] as List<dynamic>? ?? [];
            final index = chapters.indexWhere(
              (item) => item is Map<String, dynamic> && item['title'] == title,
            );
            if (index >= 0) {
              entries.add((
                subjectId: subjectId,
                subjectTitle: subject['title'] as String? ?? subjectId,
                title: title,
                destination:
                    '${AppRoutes.subjectDetail(subjectId)}/lessons?chapter=$index',
                favoriteKey: key,
                pdfAssetPath: null,
                isPdf: false,
              ));
              continue;
            }

            final legacy = _legacyCatalog[subjectId] as Map<String, dynamic>?;
            final legacyChapters = legacy?['chapters'] as List<dynamic>? ?? [];
            if (legacyChapters.any((item) =>
                item is Map<String, dynamic> && item['title'] == title)) {
              entries.add((
                subjectId: subjectId,
                subjectTitle: subject['title'] as String? ?? subjectId,
                title: title,
                destination: AppRoutes.subjectDetail(subjectId),
                favoriteKey: key,
                pdfAssetPath: null,
                isPdf: false,
              ));
            }
          }

          if (entries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const IconBadge(
                      icon: Icons.bookmark_border_rounded,
                      color: Color(0xFF0284C7),
                      size: 72,
                    ),
                    const SizedBox(height: AppSpace.lg),
                    Text(
                      'هنوز مطلبی نشان نکرده‌ای.',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'در صفحهٔ هر فصل یا کنار PDF جزوه و نمونه‌سؤال، روی نشانک بزن تا اینجا ذخیره شود.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final entry = entries[index];
              return Card(
                child: ListTile(
                  leading: IconBadge(
                    icon: entry.isPdf
                        ? Icons.picture_as_pdf_rounded
                        : Icons.bookmark_rounded,
                    color: entry.isPdf
                        ? const Color(0xFFDC2626)
                        : styleForSubject(entry.subjectId).color,
                    size: 40,
                  ),
                  title: Text(entry.title),
                  subtitle: Text(entry.subjectTitle),
                  onTap: () {
                    final assetPath = entry.pdfAssetPath;
                    if (assetPath != null) {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PdfReaderScreen(
                            assetPath: assetPath,
                            title: '${entry.title} ${entry.subjectTitle}',
                          ),
                        ),
                      );
                    } else {
                      context.go(entry.destination);
                    }
                  },
                  trailing: IconButton(
                    tooltip: 'حذف از علاقه‌مندی‌ها',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => ref
                        .read(favoritesProvider.notifier)
                        .toggle(entry.favoriteKey),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
