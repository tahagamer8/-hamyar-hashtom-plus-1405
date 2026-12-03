import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hamyar_hashtom_plus/core/theme/app_theme.dart';
import 'package:hamyar_hashtom_plus/features/ai/presentation/screens/ai_chat_screen.dart';

const _catalog = r'''
{
  "math": {
    "title": "ریاضی",
    "chapters": [{
      "title": "عددهای صحیح و گویا",
      "summary": "عددهای گویا را می‌توان به صورت کسر نوشت.",
      "points": ["قرینهٔ هر عدد با تغییر علامت آن به دست می‌آید."],
      "example": "مثال: ۱/۲ + ۱/۳ را حساب کن.",
      "solutionSteps": ["مخرج مشترک ۶ انتخاب می‌کنیم."],
      "commonMistakes": ["در جمع کسرها ابتدا مخرج مشترک بگیر."],
      "questions": []
    }, {
      "title": "زاویه‌ها",
      "summary": "زاویه از دو نیم‌خط با مبدأ مشترک تشکیل می‌شود.",
      "points": ["مبدأ دو نیم‌خط رأس زاویه است."],
      "example": "اندازه زاویه را با نقاله می‌سنجیم.",
      "solutionSteps": ["مرکز نقاله را روی رأس قرار بده."],
      "commonMistakes": ["واحد اندازه‌گیری زاویه درجه است."],
      "questions": []
    }]
  }
}
''';

/// Fails the first [failures] catalog reads, then serves the catalog.
class _FlakyBundle extends CachingAssetBundle {
  _FlakyBundle({this.failures = 0});

  int failures;

  @override
  Future<ByteData> load(String key) async {
    if (key != 'assets/content/catalog_fa.json') {
      throw FlutterError('Unexpected test asset: $key');
    }
    if (failures > 0) {
      failures--;
      throw FlutterError('catalog unavailable');
    }
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(_catalog)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final data = await load(key);
    return utf8.decode(data.buffer.asUint8List());
  }
}

Widget _app(
  AssetBundle bundle, {
  ThemeData? theme,
  double textScale = 1,
}) =>
    MaterialApp(
      theme: theme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: Directionality(
          textDirection: TextDirection.rtl,
          child: child!,
        ),
      ),
      home: DefaultAssetBundle(bundle: bundle, child: const AiChatScreen()),
    );

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 7; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('shows a loading state and keeps the input disabled until ready',
      (tester) async {
    await tester.pumpWidget(_app(_FlakyBundle()));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('در حال آماده‌سازی محتوای درس‌ها...'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);

    await _settle(tester);
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
  });

  testWidgets('shows an error with retry when the content cannot load',
      (tester) async {
    final bundle = _FlakyBundle(failures: 1);
    await tester.pumpWidget(_app(bundle));
    await _settle(tester);

    expect(find.text('تلاش دوباره'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);

    await tester.tap(find.text('تلاش دوباره'));
    await _settle(tester);
    expect(find.text('تلاش دوباره'), findsNothing);
    expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
  });

  testWidgets('a request for an example works even if the word is absent',
      (tester) async {
    await tester.pumpWidget(_app(_FlakyBundle()));
    await _settle(tester);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('زاویه‌ها').last);
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'یک مثال و مراحل حل بده');
    await tester.tap(find.byTooltip('پاسخ از محتوای فهمینو'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('مرکز نقاله را روی رأس قرار بده.'), findsOneWidget);
    expect(find.textContaining('پیدا نکردم'), findsNothing);
  });

  testWidgets('a topic word that is not in the chapter is still reported',
      (tester) async {
    await tester.pumpWidget(_app(_FlakyBundle()));
    await _settle(tester);

    await tester.enterText(find.byType(TextField), 'مثال از فوتبال');
    await tester.tap(find.byTooltip('پاسخ از محتوای فهمینو'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('پیدا نکردم'), findsOneWidget);
  });

  testWidgets('a suggestion chip asks the question for the chapter',
      (tester) async {
    await tester.pumpWidget(_app(_FlakyBundle()));
    await _settle(tester);

    await tester.tap(find.text('اشتباهات رایج این فصل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('در جمع کسرها ابتدا مخرج مشترک بگیر.'), findsOneWidget);
  });

  for (final dark in const [false, true]) {
    testWidgets('fits at 320px with large text, ${dark ? 'dark' : 'light'}',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(_app(
        _FlakyBundle(),
        theme: dark ? AppTheme.dark() : AppTheme.light(),
        textScale: 1.6,
      ));
      await _settle(tester);
      expect(tester.takeException(), isNull);

      await tester.enterText(find.byType(TextField), 'عددهای گویا چیست؟');
      await tester.tap(find.byTooltip('پاسخ از محتوای فهمینو'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  }
}
