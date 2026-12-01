import 'dart:convert';

import 'package:flutter/material.dart';

enum _CatalogStatus { loading, ready, failed }

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _visibleMessages = <_ChatMessage>[];
  Map<String, dynamic> _catalog = {};
  String? _selectedSubjectId;
  int _selectedChapterIndex = 0;
  bool _catalogRequested = false;
  _CatalogStatus _status = _CatalogStatus.loading;

  /// Words that state what kind of help is wanted, not which topic. A request
  /// made only of these words refers to the whole selected chapter.
  static const _genericWords = {
    'خلاصه', 'فصل', 'درس', 'بخش', 'مثال', 'حل', 'مرحله', 'مراحل', 'گام',
    'سوال', 'سؤال', 'آزمون', 'تست', 'تمرین', 'تمرینی', 'چند',
    'اشتباه', 'اشتباهات', 'رایج', 'نکته', 'نکات', 'خطا', 'غلط',
    'توضیح', 'بگو', 'بده', 'شده', 'ای',
  };

  static const _suggestions = [
    'خلاصه این فصل',
    'یک مثال و مراحل حل',
    'چند سؤال تمرینی',
    'اشتباهات رایج این فصل',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_catalogRequested) {
      _catalogRequested = true;
      _loadCatalog(DefaultAssetBundle.of(context));
    }
  }

  void _retryLoad() {
    setState(() => _status = _CatalogStatus.loading);
    _loadCatalog(DefaultAssetBundle.of(context));
  }

  Future<void> _loadCatalog(AssetBundle bundle) async {
    try {
      final raw = await bundle.loadString('assets/content/catalog_fa.json');
      final decoded = jsonDecode(raw);
      if (!mounted) return;
      if (decoded is! Map<String, dynamic> || decoded.isEmpty) {
        setState(() => _status = _CatalogStatus.failed);
        return;
      }
      // Load the independently versioned subject packs first, matching the
      // lesson and search screens so the offline helper sees current content.
      for (final id in decoded.keys.toList()) {
        try {
          final packRaw = await bundle.loadString('assets/content/subjects/$id.json');
          final pack = jsonDecode(packRaw);
          if (pack is Map<String, dynamic> &&
              pack['subjectId'] == id &&
              pack['title'] is String &&
              pack['chapters'] is List &&
              (pack['chapters'] as List).isNotEmpty) {
            decoded[id] = pack;
          }
        } on FlutterError {
          // Retain the legacy catalog entry when no separate pack exists.
        } on FormatException {
          // Retain the legacy catalog entry when a pack is malformed.
        } on TypeError {
          // Reject invalid pack shapes without breaking the offline helper.
        }
      }
      if (!mounted) return;
      setState(() {
        _catalog = decoded;
        _selectedSubjectId = decoded.keys.first;
        _selectedChapterIndex = 0;
        _status = _CatalogStatus.ready;
      });
    } catch (_) {
      if (mounted) setState(() => _status = _CatalogStatus.failed);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String _normalise(String value) => value
      .toLowerCase()
      .replaceAll('ي', 'ی')
      .replaceAll('ك', 'ک')
      .replaceAll(RegExp('[\u064B-\u0652\u0670]'), '')
      .replaceAll(RegExp('[^0-9a-zA-Z\u0621-\u06CC]+'), ' ')
      .trim();

  Set<String> _tokens(String value) {
    const stopWords = {
      'و', 'در', 'از', 'به', 'را', 'که', 'این', 'آن', 'برای', 'با',
      'چیست', 'چگونه', 'کدام', 'است', 'هست', 'شود', 'می', 'یک', 'من',
      'لطفا', 'لطفاً', 'میشه', 'کن', 'کنید',
    };
    return _normalise(value)
        .split(' ')
        .where((word) => word.length > 1 && !stopWords.contains(word))
        .toSet();
  }

  int _score(String text, Set<String> tokens) {
    final textTokens = _tokens(text);
    return tokens.intersection(textTokens).length;
  }

  String _searchable(Map<String, dynamic> chapter) {
    final points = (chapter['points'] as List<dynamic>? ?? []).whereType<String>();
    final questions = (chapter['questions'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((item) => item['question'])
        .whereType<String>();
    return [
      chapter['title'] as String? ?? '',
      chapter['summary'] as String? ?? '',
      chapter['example'] as String? ?? '',
      ...points,
      ...questions,
      ...((chapter['solutionSteps'] as List<dynamic>? ?? []).whereType<String>()),
      ...((chapter['commonMistakes'] as List<dynamic>? ?? []).whereType<String>()),
    ].join(' ');
  }

  String _answerLocally(String question) {
    final subject = _selectedSubjectId == null
        ? null
        : _catalog[_selectedSubjectId];
    if (subject is! Map<String, dynamic>) {
      return 'محتوای این درس هنوز روی دستگاه بارگذاری نشده است. بعداً دوباره بخش درس‌ها را بررسی کن.';
    }

    final chapters = (subject['chapters'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .toList();
    if (chapters.isEmpty) return 'برای این درس هنوز محتوای آموزشی ثبت نشده است.';

    final tokens = _tokens(question);
    // Only the words that name a topic have to occur in the chapter; words
    // such as "example" or "mistakes" only choose what to show.
    final topic = tokens.difference(_genericWords);

    final index = _selectedChapterIndex >= chapters.length
        ? chapters.length - 1
        : _selectedChapterIndex;
    // Search only within the chapter explicitly selected by the learner.
    final chapter = chapters[index];
    if (topic.isNotEmpty && _score(_searchable(chapter), topic) == 0) {
      return 'در فصل انتخاب‌شده مطلبی با این واژه‌ها پیدا نکردم. فصل دیگری را انتخاب کن یا پرسشت را با واژه‌های همان درس بازنویسی کن.';
    }

    final asksForExample = RegExp('مثال|حل|مرحله|گام|محاسبه|تمرین').hasMatch(question);
    final asksForQuestions = RegExp('سوال|سؤال|آزمون|تست|تمرین').hasMatch(question);
    final asksForMistakes = RegExp('اشتباه|خطا|غلط|نکته|نکات').hasMatch(question);
    final out = StringBuffer()
      ..writeln('راهنمای هوشمند فهمینو — ${subject['title'] as String? ?? 'درس'}')
      ..writeln('این پاسخ از محتوای ذخیره‌شده در برنامه پیدا شده است؛ مدل هوش مصنوعی مولد نیست.')
      ..writeln();

    out.writeln('**${chapter['title'] as String? ?? 'بخش آموزشی'}**');
    final summary = chapter['summary'] as String? ?? '';
    if (summary.isNotEmpty) {
      out.writeln(summary);
      out.writeln();
    }

    final points =
        (chapter['points'] as List<dynamic>? ?? []).whereType<String>().toList();
    final relevantPoints = topic.isEmpty
        ? points.take(4).toList()
        : points.where((point) => _score(point, topic) > 0).take(4).toList();
    final chosenPoints =
        relevantPoints.isNotEmpty ? relevantPoints : points.take(3).toList();
    if (chosenPoints.isNotEmpty) {
      out.writeln('نکته‌های مرتبط:');
      for (final point in chosenPoints) {
        out.writeln('• $point');
      }
      out.writeln();
    }

    if (asksForExample) {
      final example = chapter['example'] as String? ?? '';
      final steps = (chapter['solutionSteps'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList();
      if (example.isNotEmpty) out.writeln('مثال آموزشی: $example');
      if (steps.isNotEmpty) {
        out.writeln('مراحل ثبت‌شده در فهمینو:');
        for (var i = 0; i < steps.length; i++) {
          out.writeln('${i + 1}. ${steps[i]}');
        }
      }
      out.writeln();
    }

    if (asksForQuestions) {
      final questions = (chapter['questions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .take(3)
          .toList();
      if (questions.isNotEmpty) {
        out.writeln('چند پرسش تمرینی از همین بخش:');
        for (var i = 0; i < questions.length; i++) {
          out.writeln('${i + 1}. ${questions[i]['question'] as String? ?? ''}');
        }
      }
      out.writeln();
    }

    if (asksForMistakes) {
      final mistakes = (chapter['commonMistakes'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList();
      if (mistakes.isNotEmpty) {
        out.writeln('اشتباهات رایج این درس:');
        for (final mistake in mistakes) {
          out.writeln('• $mistake');
        }
        out.writeln();
      } else {
        out.writeln('برای این فصل هنوز نکتهٔ اشتباهات رایج ثبت نشده است.');
      }
    }

    out.write('این راهنما فقط محتوای ذخیرهٔ فهمینو را جست‌وجو می‌کند و پاسخ‌ساز اینترنتی نیست. محتوای درس‌ها را با کتاب رسمی مدرسه تطبیق بده.');
    return out.toString();
  }

  void _send() {
    if (_status != _CatalogStatus.ready) return;
    final question = _controller.text.trim();
    if (question.isEmpty) return;

    _controller.clear();
    final answer = _answerLocally(question);
    setState(() {
      _visibleMessages.add(_ChatMessage(text: question, isUser: true));
      _visibleMessages.add(_ChatMessage(text: answer, isUser: false));
    });
    _scrollToBottom();
  }

  void _ask(String text) {
    _controller.text = text;
    _send();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildHeaderBody(ThemeData theme) {
    switch (_status) {
      case _CatalogStatus.loading:
        return const Padding(
          padding: EdgeInsets.only(top: 10),
          child: Column(
            children: [
              LinearProgressIndicator(),
              SizedBox(height: 8),
              Text('در حال آماده‌سازی محتوای درس‌ها...'),
            ],
          ),
        );
      case _CatalogStatus.failed:
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            children: [
              Text(
                'محتوای درس‌ها بارگذاری نشد و راهنما فعلاً نمی‌تواند پاسخ بدهد.',
                textAlign: TextAlign.center,
                style: TextStyle(color: theme.colorScheme.error),
              ),
              const SizedBox(height: 8),
              FilledButton.tonal(
                onPressed: _retryLoad,
                child: const Text('تلاش دوباره'),
              ),
            ],
          ),
        );
      case _CatalogStatus.ready:
        final subject =
            _selectedSubjectId == null ? null : _catalog[_selectedSubjectId];
        final chapters = subject is Map<String, dynamic>
            ? (subject['chapters'] as List<dynamic>? ?? [])
                .whereType<Map<String, dynamic>>()
                .toList()
            : <Map<String, dynamic>>[];
        final selectedIndex = chapters.isEmpty
            ? 0
            : (_selectedChapterIndex >= chapters.length
                ? chapters.length - 1
                : _selectedChapterIndex);
        return Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Column(
            children: [
              DropdownButtonFormField<String>(
                initialValue: _selectedSubjectId,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'درس',
                  isDense: true,
                ),
                items: [
                  for (final entry in _catalog.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(
                        entry.value is Map<String, dynamic>
                            ? (entry.value['title'] as String? ?? entry.key)
                            : entry.key,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _selectedSubjectId = value;
                  _selectedChapterIndex = 0;
                }),
              ),
              if (chapters.isNotEmpty) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: selectedIndex,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'فصل یا درس',
                    isDense: true,
                  ),
                  items: [
                    for (var i = 0; i < chapters.length; i++)
                      DropdownMenuItem(
                        value: i,
                        child: Text(
                          chapters[i]['title'] as String? ?? 'بخش ${i + 1}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() {
                    _selectedChapterIndex = value ?? 0;
                  }),
                ),
              ],
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ready = _status == _CatalogStatus.ready;
    return Scaffold(
      appBar: AppBar(
        title: const Text('راهنمای درسی فهمینو'),
        actions: [
          IconButton(
            tooltip: 'گفت‌وگوی تازه',
            onPressed: () => setState(_visibleMessages.clear),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              color: theme.colorScheme.surfaceContainerHighest.withAlpha(110),
              child: Column(
                children: [
                  const Text(
                    'راهنمای آفلاین بر پایهٔ محتوای همین برنامه؛ پرسش‌ها از دستگاه خارج نمی‌شوند.',
                    textAlign: TextAlign.center,
                  ),
                  _buildHeaderBody(theme),
                ],
              ),
            ),
            Expanded(
              child: _visibleMessages.isEmpty
                  ? _EmptyChat(
                      suggestions: _suggestions,
                      onSuggestion: ready ? _ask : null,
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _visibleMessages.length,
                      itemBuilder: (context, index) =>
                          _MessageBubble(message: _visibleMessages[index]),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      enabled: ready,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 500,
                      textDirection: TextDirection.rtl,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'سؤالت را بنویس...',
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'پاسخ از محتوای فهمینو',
                    onPressed: ready ? _send : null,
                    icon: const Icon(Icons.search_rounded),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatMessage {
  const _ChatMessage({required this.text, required this.isUser});
  final String text;
  final bool isUser;
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});
  final _ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = message.isUser
        ? theme.colorScheme.primaryContainer
        : theme.colorScheme.surfaceContainerHighest;
    final textColor = message.isUser
        ? theme.colorScheme.onPrimaryContainer
        : theme.colorScheme.onSurface;
    return Align(
      alignment: message.isUser ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * .9,
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(18),
        ),
        child: SelectableText(
          message.text,
          textDirection: TextDirection.rtl,
          style: theme.textTheme.bodyMedium?.copyWith(color: textColor),
        ),
      ),
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat({required this.suggestions, required this.onSuggestion});

  final List<String> suggestions;
  final ValueChanged<String>? onSuggestion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.offline_bolt_rounded,
                size: 54, color: theme.colorScheme.primary),
            const SizedBox(height: 14),
            Text('از کجا شروع کنیم؟', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'مثلاً بپرس: «عددهای گویا چیست؟» یا «این تمرین را مرحله‌به‌مرحله توضیح بده.»',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final text in suggestions)
                  ActionChip(
                    label: Text(text),
                    onPressed:
                        onSuggestion == null ? null : () => onSuggestion!(text),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
