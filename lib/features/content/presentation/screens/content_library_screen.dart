import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hamyar_hashtom_plus/features/favorites/presentation/providers/favorites_provider.dart';
import 'package:hamyar_hashtom_plus/core/constants/app_feature.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_tokens.dart';
import 'package:hamyar_hashtom_plus/core/widgets/error_retry_view.dart';
import 'package:hamyar_hashtom_plus/features/quiz/presentation/screens/timed_combined_exam_screen.dart';
import 'package:hamyar_hashtom_plus/features/documents/presentation/widgets/subject_pdf_card.dart';
import 'package:hamyar_hashtom_plus/features/content/presentation/widgets/book_page_gallery.dart';

class ContentLibraryScreen extends ConsumerStatefulWidget {
  const ContentLibraryScreen({
    super.key,
    required this.subjectId,
    required this.featureId,
    this.initialChapterIndex = 0,
  });

  final String subjectId;
  final String featureId;
  final int initialChapterIndex;

  @override
  ConsumerState<ContentLibraryScreen> createState() => _ContentLibraryScreenState();
}

class _ContentLibraryScreenState extends ConsumerState<ContentLibraryScreen> {
  Future<Map<String, dynamic>>? _contentFuture;
  int _selectedChapterIndex = 0;

  @override
  void initState() {
    super.initState();
    _selectedChapterIndex = widget.initialChapterIndex < 0 ? 0 : widget.initialChapterIndex;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _contentFuture ??= _loadContent(DefaultAssetBundle.of(context), widget.subjectId);
  }

  @override
  void didUpdateWidget(covariant ContentLibraryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.subjectId != widget.subjectId ||
        oldWidget.initialChapterIndex != widget.initialChapterIndex) {
      _selectedChapterIndex = widget.initialChapterIndex < 0 ? 0 : widget.initialChapterIndex;
      _contentFuture = _loadContent(DefaultAssetBundle.of(context), widget.subjectId);
    }
  }

  bool _isValidSubjectPack(Map<String, dynamic> subject) {
    if (subject['title'] is! String || (subject['title'] as String).trim().isEmpty) {
      return false;
    }
    final chapters = subject['chapters'];
    if (chapters is! List || chapters.isEmpty) return false;
    return chapters.every((value) {
      if (value is! Map<String, dynamic>) return false;
      final title = value['title'];
      final summary = value['summary'];
      final points = value['points'];
      final example = value['example'];
      final steps = value['solutionSteps'];
      final questions = value['questions'];
      final advancedQuestions = value['advancedQuestions'];
      if (title is! String || title.trim().isEmpty ||
          summary is! String || points is! List ||
          !points.every((item) => item is String) ||
          example is! String || steps is! List ||
          !steps.every((item) => item is String) ||
          questions is! List ||
          (advancedQuestions != null && advancedQuestions is! List)) {
        return false;
      }
      final allQuestions = [
        ...questions,
        ...(advancedQuestions as List<dynamic>? ?? const []),
      ];
      return allQuestions.every((item) {
        if (item is! Map<String, dynamic>) return false;
        final options = item['options'];
        final answer = item['answer'];
        return item['question'] is String &&
            (item['question'] as String).trim().isNotEmpty &&
            options is List && options.length >= 2 &&
            options.every((option) => option is String) &&
            answer is int && answer >= 0 && answer < options.length &&
            item['explanation'] is String;
      });
    });
  }

  Future<Map<String, dynamic>> _loadContent(
      AssetBundle bundle, String subjectId) async {
    // Prefer a separately versioned pack, but reject malformed data before UI casts.
    try {
      final raw = await bundle.loadString('assets/content/subjects/$subjectId.json');
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> &&
          decoded['subjectId'] == subjectId &&
          _isValidSubjectPack(decoded)) {
        return decoded;
      }
    } on FlutterError {
      // Use the legacy catalog for older installations.
    } on FormatException {
      // Use the legacy catalog if a pack is malformed JSON.
    } on TypeError {
      // Reject malformed pack shape and try the legacy catalog.
    }

    final raw = await bundle.loadString('assets/content/catalog_fa.json');
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw StateError('ساختار فهرست محتوای برنامه معتبر نیست.');
    }
    final subject = decoded[subjectId];
    if (subject is! Map<String, dynamic> ||
        !_isValidSubjectPack(subject)) {
      throw StateError('محتوای این درس ناقص یا نامعتبر است.');
    }
    return subject;
  }

  AppFeature get _feature => AppFeature.values.firstWhere(
        (item) => item.name == widget.featureId,
        orElse: () => AppFeature.lessons,
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _feature == AppFeature.quiz ? null : AppBar(title: Text(_feature.title)),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _contentFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return ErrorRetryView(
              message: 'محتوای این بخش هنوز آماده نشده است. می‌توانی دوباره تلاش کنی.',
              onRetry: () => setState(() {
                _contentFuture = _loadContent(
                  DefaultAssetBundle.of(context),
                  widget.subjectId,
                );
              }),
            );
          }
          final subject = snapshot.data!;
          final chapters = (subject['chapters'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();
          if (_feature == AppFeature.quiz) {
            return TimedCombinedExamScreen(
              subjectTitle: subject['title'] as String? ?? 'درس',
              chapters: chapters,
            );
          }
          if (_feature == AppFeature.notes) {
            return ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  subject['title'] as String? ?? 'درس',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text(
                  'جزوهٔ این درس به‌صورت PDF و با فصل‌بندی درون فایل ارائه شده است.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                SubjectPdfCard(
                  subjectId: widget.subjectId,
                  subjectTitle: subject['title'] as String? ?? 'درس',
                ),
              ],
            );
          }
          if (_feature == AppFeature.sampleExams) {
            final theme = Theme.of(context);
            final titleStyle = theme.textTheme.titleMedium;
            final subjectTitle = subject['title'] as String? ?? 'درس';
            Widget section({
              required IconData icon,
              required String title,
              required String subtitle,
              required Widget child,
            }) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(icon, color: theme.colorScheme.onSecondaryContainer),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: titleStyle),
                              const SizedBox(height: 2),
                              Text(subtitle, style: theme.textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    child,
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.quiz_rounded,
                              size: 25, color: theme.colorScheme.onPrimaryContainer),
                          const SizedBox(width: 9),
                          Text('مرکز تمرین و ارزیابی',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                              )),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(subjectTitle,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.onPrimaryContainer,
                          )),
                      const SizedBox(height: 6),
                      Text(
                        'نمونه‌سؤال‌ها را بر اساس فصل یا نوبت انتخاب کن و پاسخ‌نامه را در PDFخوان فهمینو ببین.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                section(
                  icon: Icons.menu_book_rounded,
                  title: 'نمونه‌سؤال فصل‌به‌فصل',
                  subtitle: 'تمرین موضوعی برای مرور هر بخش از کتاب',
                  child: SubjectPdfCard(
                    subjectId: widget.subjectId,
                    subjectTitle: subjectTitle,
                    questionsOnly: true,
                  ),
                ),
                section(
                  icon: Icons.event_note_rounded,
                  title: 'آزمون‌های نوبتی',
                  subtitle: 'جمع‌بندی مباحث نیم‌سال اول و دوم',
                  child: Column(
                    children: [
                      SubjectPdfCard(
                        subjectId: widget.subjectId,
                        subjectTitle: subjectTitle,
                        questionsOnly: true,
                        examType: 'firstTerm',
                      ),
                      SubjectPdfCard(
                        subjectId: widget.subjectId,
                        subjectTitle: subjectTitle,
                        questionsOnly: true,
                        examType: 'secondTerm',
                      ),
                    ],
                  ),
                ),
                section(
                  icon: Icons.psychology_alt_rounded,
                  title: 'تمرین‌های پیشرفته',
                  subtitle: 'پرسش‌های استدلالی برای به چالش کشیدن یادگیری',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SubjectPdfCard(
                        subjectId: widget.subjectId,
                        subjectTitle: subjectTitle,
                        questionsOnly: true,
                        examType: 'gifted',
                      ),
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 4, end: 4, bottom: 4),
                        child: Text(
                          'این پرسش‌ها تألیفی‌اند و آزمون رسمی سمپاد محسوب نمی‌شوند.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }
          if (chapters.isEmpty) {
            return const Center(child: Text('برای این درس هنوز فصلی ثبت نشده است.'));
          }
          final selectedIndex = _selectedChapterIndex < 0
              ? 0
              : (_selectedChapterIndex >= chapters.length ? chapters.length - 1 : _selectedChapterIndex);
          final selectedChapter = chapters[selectedIndex];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(subject['title'] as String? ?? 'درس',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text('ابتدا فصل یا درس موردنظرت را انتخاب کن.',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 14),
              if (_feature == AppFeature.lessons)
                SubjectPdfCard(
                  subjectId: widget.subjectId,
                  subjectTitle: subject['title'] as String? ?? 'درس',
                ),
              DropdownButtonFormField<int>(
                value: selectedIndex,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'انتخاب فصل یا درس',
                  prefixIcon: Icon(Icons.menu_book_rounded),
                ),
                items: [
                  for (var i = 0; i < chapters.length; i++)
                    DropdownMenuItem<int>(
                      value: i,
                      child: Text(
                        '${i + 1}. ${chapters[i]['title'] as String? ?? 'درس'}'
                        '${chapters[i]['pageStart'] is int ? '  •  صفحه ${chapters[i]['pageStart']}' : ''}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _selectedChapterIndex = value ?? 0;
                }),
              ),
              const SizedBox(height: AppSpace.sm),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: (selectedIndex + 1) / chapters.length,
                        minHeight: 6,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  Text(
                    '${selectedIndex + 1} از ${chapters.length}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _ChapterContent(
                chapter: selectedChapter,
                feature: _feature,
                favoriteKey: '${widget.subjectId}::${selectedChapter['title']}',
              ),
              if (chapters.length > 1)
                Row(
                  children: [
                    TextButton.icon(
                      onPressed: selectedIndex > 0
                          ? () => setState(() => _selectedChapterIndex = selectedIndex - 1)
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                      label: const Text('درس قبلی'),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: selectedIndex < chapters.length - 1
                          ? () => setState(() => _selectedChapterIndex = selectedIndex + 1)
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                      label: const Text('درس بعدی'),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ChapterContent extends ConsumerWidget {
  const _ChapterContent({required this.chapter, required this.feature, required this.favoriteKey});
  final Map<String, dynamic> chapter;
  final AppFeature feature;
  final String favoriteKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final title = chapter['title'] as String? ?? 'درس';
    final summary = chapter['summary'] as String? ?? '';
    final points = (chapter['points'] as List<dynamic>? ?? []).cast<String>();
    final steps = (chapter['solutionSteps'] as List<dynamic>? ?? [])
        .cast<String>();
    final mistakes = (chapter['commonMistakes'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList(growable: false);
    final questions =
        (chapter['questions'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    final pageAssets = (chapter['bookPageImages'] as List<dynamic>? ?? [])
        .whereType<String>()
        .toList(growable: false);

    if (feature == AppFeature.quiz) {
      return _QuizChapter(title: title, questions: questions);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
                IconButton(
                  tooltip: ref.watch(favoritesProvider).contains(favoriteKey) ? 'حذف از علاقه‌مندی‌ها' : 'افزودن به علاقه‌مندی‌ها',
                  onPressed: () => ref.read(favoritesProvider.notifier).toggle(favoriteKey),
                  icon: Icon(ref.watch(favoritesProvider).contains(favoriteKey) ? Icons.bookmark_rounded : Icons.bookmark_add_outlined),
                ),
              ],
            ),
            if (chapter['pageStart'] is int) ...[
              const SizedBox(height: 4),
              Text(
                chapter['pageEnd'] is int
                    ? 'محدودهٔ کتاب درسی: صفحه ${chapter['pageStart']} تا ${chapter['pageEnd']}'
                    : 'شروع این بخش در کتاب: صفحه ${chapter['pageStart']}',
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.primary),
              ),
            ],
            if (chapter['curriculumInstruction'] is String &&
                (chapter['curriculumInstruction'] as String).trim().isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer.withAlpha(110),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: theme.colorScheme.onSecondaryContainer, size: 19),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        chapter['curriculumInstruction'] as String,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (chapter['textbookLessons'] is List &&
                (chapter['textbookLessons'] as List).isNotEmpty) ...[
              const SizedBox(height: 8),
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsetsDirectional.only(start: 8, bottom: 8),
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('درس‌های این فصل در کتاب'),
                subtitle: Text('${(chapter['textbookLessons'] as List).length} درس'),
                children: [
                  for (final item in (chapter['textbookLessons'] as List)
                      .whereType<Map<String, dynamic>>())
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(item['title'] as String? ?? 'درس'),
                      trailing: item['pageStart'] is int
                          ? Text('صفحه ${item['pageStart']}')
                          : null,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            if (feature == AppFeature.notes ||
                feature == AppFeature.solutions ||
                feature == AppFeature.sampleExams) ...[
              BookPageGallery(pageAssets: pageAssets),
              const SizedBox(height: 12),
            ],
            if (feature == AppFeature.lessons) ...[
              Text(summary, style: theme.textTheme.bodyMedium),
              if (points.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('نکته‌های کلیدی', style: theme.textTheme.titleSmall),
                for (final point in points)
                  _Bullet(text: point),
              ],
              if (mistakes.isNotEmpty) ...[
                const SizedBox(height: 12),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  leading: Icon(Icons.lightbulb_outline_rounded,
                      color: theme.colorScheme.tertiary),
                  title: const Text('اشتباهات رایج'),
                  subtitle: Text('${mistakes.length} نکته برای بررسی پاسخ‌ها'),
                  children: [for (final mistake in mistakes) _Bullet(text: mistake)],
                ),
              ],
            ] else if (feature == AppFeature.notes) ...[
              for (final point in points) _Bullet(text: point),
            ] else if (feature == AppFeature.solutions) ...[
              _SolutionNote(theme: theme),
              const SizedBox(height: 12),
              Text('مثال', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(chapter['example'] as String? ?? 'مثال آموزشی',
                  style: theme.textTheme.bodyMedium),
              if (steps.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('مراحل کار', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
              ],
              for (var i = 0; i < steps.length; i++)
                _StepRow(
                  number: i + 1,
                  text: steps[i],
                  isLast: i == steps.length - 1,
                ),
            ] else if (feature == AppFeature.sampleExams) ...[
              for (var i = 0; i < questions.length; i++)
                _ReadOnlyQuestion(question: questions[i], number: i + 1),
            ],
          ],
        ),
      ),
    );
  }
}

/// States honestly what the step-by-step section is: a worked example and a
/// suggested method for the chapter, not the textbook's answer key.
class _SolutionNote extends StatelessWidget {
  const _SolutionNote({required this.theme});
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.secondaryContainer.withAlpha(110),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded,
              color: colors.onSecondaryContainer, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'مثال و مراحل پیشنهادی هر فصل؛ جایگزین پاسخ‌نامهٔ رسمی کتاب نیست.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSecondaryContainer,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One numbered step with a connector line to the next step.
class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.number,
    required this.text,
    required this.isLast,
  });
  final int number;
  final String text;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.primaryContainer,
                ),
                child: Text(
                  '$number',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 2),
                    color: colors.outlineVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12, top: 2),
              child: Text(text, style: theme.textTheme.bodyMedium),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('•  '),
            Expanded(child: Text(text)),
          ],
        ),
      );
}

class _ReadOnlyQuestion extends StatefulWidget {
  const _ReadOnlyQuestion({required this.question, required this.number});
  final Map<String, dynamic> question;
  final int number;

  @override
  State<_ReadOnlyQuestion> createState() => _ReadOnlyQuestionState();
}

class _ReadOnlyQuestionState extends State<_ReadOnlyQuestion> {
  bool _showAnswer = false;

  @override
  Widget build(BuildContext context) {
    final options = (widget.question['options'] as List<dynamic>? ?? []).cast<String>();
    final answer = widget.question['answer'] as int? ?? -1;
    final hasAnswer = answer >= 0 && answer < options.length;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${widget.number}. ${widget.question['question']}',
              style: Theme.of(context).textTheme.titleSmall),
          for (var i = 0; i < options.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text('${String.fromCharCode(65 + i)}) ${options[i]}'),
            ),
          const SizedBox(height: 5),
          TextButton.icon(
            onPressed: () => setState(() => _showAnswer = !_showAnswer),
            icon: Icon(_showAnswer ? Icons.visibility_off_outlined : Icons.visibility_outlined),
            label: Text(_showAnswer ? 'پنهان کردن پاسخ' : 'نمایش پاسخ و توضیح'),
          ),
          if (_showAnswer) ...[
            Text(
              'پاسخ: ${hasAnswer ? options[answer] : 'ثبت نشده'}',
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
            ),
            if (widget.question['explanation'] is String)
              Text(widget.question['explanation'] as String),
          ],
          const Divider(height: 24),
        ],
      ),
    );
  }
}

class _QuizChapter extends StatefulWidget {
  const _QuizChapter({required this.title, required this.questions});
  final String title;
  final List<Map<String, dynamic>> questions;

  @override
  State<_QuizChapter> createState() => _QuizChapterState();
}

class _QuizChapterState extends State<_QuizChapter> {
  final Map<int, int> _answers = {};
  final Set<int> _checked = {};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            const Text('پاسخ‌ها را انتخاب کن و نتیجه را بررسی کن.'),
            for (var q = 0; q < widget.questions.length; q++)
              _buildQuestion(context, q, widget.questions[q]),
            if (widget.questions.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() {
                    _answers.clear();
                    _checked.clear();
                  }),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('شروع دوباره'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestion(
      BuildContext context, int index, Map<String, dynamic> question) {
    final options =
        (question['options'] as List<dynamic>? ?? []).cast<String>();
    final correct = question['answer'] as int? ?? -1;
    final checked = _checked.contains(index);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${index + 1}. ${question['question']}',
              style: Theme.of(context).textTheme.titleSmall),
          RadioGroup<int>(
            groupValue: _answers[index],
            onChanged: (value) {
              if (!checked && value != null) {
                setState(() => _answers[index] = value);
              }
            },
            child: IgnorePointer(
              ignoring: checked,
              child: Column(
                children: [
                  for (var option = 0; option < options.length; option++)
                    RadioListTile<int>(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      value: option,
                      title: Text(options[option]),
                    ),
                ],
              ),
            ),
          ),
          if (!checked)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonal(
                onPressed: _answers.containsKey(index)
                    ? () => setState(() => _checked.add(index))
                    : null,
                child: const Text('بررسی پاسخ'),
              ),
            )
          else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ( _answers[index] == correct
                        ? Colors.green
                        : Theme.of(context).colorScheme.error)
                    .withAlpha(18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${_answers[index] == correct ? 'آفرین، پاسخ درست است.' : 'پاسخ درست: ${correct >= 0 && correct < options.length ? options[correct] : 'ثبت نشده'}'}\n'
                '${question['explanation'] ?? ''}',
              ),
            ),
          const Divider(height: 24),
        ],
      ),
    );
  }
}
