import 'package:hamyar_hashtom_plus/core/utils/persian_digits.dart';

/// Human readable size of a PDF in Persian digits and units.
String formatPdfSize(int bytes) {
  if (bytes < 1024) {
    return '${bytes.toString().toPersianDigits()} بایت';
  }
  if (bytes < 1024 * 1024) {
    final kilobytes = (bytes / 1024).round();
    return '${kilobytes.toString().toPersianDigits()} کیلوبایت';
  }
  final megabytes = (bytes / (1024 * 1024))
      .toStringAsFixed(1)
      .replaceAll('.', '٫')
      .toPersianDigits();
  return '$megabytes مگابایت';
}
