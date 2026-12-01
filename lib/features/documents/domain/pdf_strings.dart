import 'package:hamyar_hashtom_plus/core/utils/persian_digits.dart';
import 'package:hamyar_hashtom_plus/features/documents/domain/pdf_size.dart';

/// Every user-visible string of the PDF feature, in one place so the UI and
/// the tests cannot drift apart.
abstract final class PdfStrings {
  // Actions. The first two are pinned by existing tests.
  static const String open = 'نمایش داخل برنامه';
  static const String download = 'دانلود PDF';
  static const String downloaded = 'دانلود شده';
  static const String saving = 'در حال ذخیره';
  static const String retry = 'تلاش دوباره';
  static const String deleteTooltip = 'حذف نسخهٔ ذخیره‌شده';

  // Document status.
  static const String checking = 'در حال بررسی فایل...';
  static const String unavailable = 'این فایل در این نسخه موجود نیست.';
  static const String bundled = 'داخل برنامه است و بدون اینترنت باز می‌شود.';
  static const String storageFull =
      'فضای کافی برای ذخیرهٔ فایل نیست؛ مقداری از حافظهٔ دستگاه را آزاد کن و دوباره امتحان کن.';
  static const String saveFailed =
      'ذخیرهٔ فایل کامل نشد و نسخهٔ ناقص حذف شد. دوباره تلاش کن.';

  static String savingProgress(int percent) =>
      'در حال ذخیره... ${percent.toString().toPersianDigits()}٪';

  static String savedNote(int bytes) =>
      'ذخیره‌شده در حافظهٔ برنامه • ${formatPdfSize(bytes)}';

  // Reader.
  static const String readerUnavailable =
      'این فایل در این نسخه از برنامه موجود نیست.';
  static const String readerUnavailableHint =
      'نسخهٔ ذخیره‌شده‌ای هم روی این دستگاه پیدا نشد.';
  static const String readerOpenFailed = 'باز کردن این فایل PDF ممکن نشد.';
  static const String readerOpenFailedHint =
      'این مشکل مربوط به اینترنت نیست. اگر نسخهٔ ذخیره‌شده خراب باشد، حذف می‌شود و نسخهٔ داخل برنامه باز می‌شود.';
  static const String back = 'بازگشت';

  // Library screen.
  static const String libraryTitle = 'کتابخانهٔ PDF';
  static const String libraryLink = 'فهرست PDFهای همهٔ درس‌ها';
  static const String libraryPerSubject = 'PDF هر درس';
  static const String libraryNoneBundled =
      'در این نسخه از برنامه هیچ فایل PDF همراه نیست.';
  static const String deleteAll = 'حذف نسخه‌های ذخیره‌شده';
  static const String deleteAllTitle = 'حذف نسخه‌های ذخیره‌شده؟';
  static const String deleteAllBody =
      'فایل‌های همراه برنامه پاک نمی‌شوند و همچنان بدون اینترنت باز می‌شوند؛ فقط نسخه‌های ذخیره‌شده حذف می‌شوند.';
  static const String delete = 'حذف';
  static const String cancel = 'انصراف';

  static String libraryBundled(int bundled, int total) =>
      '${bundled.toString().toPersianDigits()} از ${total.toString().toPersianDigits()} '
      'فایل PDF در این نسخه همراه برنامه است';

  static String librarySaved(int count, int bytes) =>
      '${count.toString().toPersianDigits()} فایل ذخیره‌شده • ${formatPdfSize(bytes)}';
}
