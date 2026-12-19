import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('prime-check question for 37 selects the complete divisor set', () async {
    final raw = await rootBundle.loadString('assets/content/subjects/math.json');
    final pack = jsonDecode(raw) as Map<String, dynamic>;
    final chapters = pack['chapters'] as List<dynamic>;
    final primes = chapters.cast<Map<String, dynamic>>().singleWhere(
      (chapter) => chapter['title'] == 'عددهای اول',
    );
    final questions = primes['questions'] as List<dynamic>;
    final question = questions.cast<Map<String, dynamic>>().singleWhere(
      (item) => (item['question'] as String).contains('بررسی اول بودن ۳۷'),
    );
    final options = question['options'] as List<dynamic>;

    expect(options[question['answer'] as int], '۲، ۳ و ۵');
    expect((question['explanation'] as String), contains('۲ و ۳ و ۵'));
  });
}
