import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamyar_hashtom_plus/features/documents/data/pdf_repository.dart';

/// The PDF repository of the app; tests override it with a fake.
final pdfRepositoryProvider = Provider<PdfRepository>(
  (ref) => PdfRepository.shared,
);
