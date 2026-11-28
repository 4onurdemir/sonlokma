import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gunsonu/core/widgets/app_snackbar.dart';
import 'package:gunsonu/core/widgets/code_input.dart';

/// Panoyu taklit eder: `Clipboard.hasStrings` / `getData` / `setData`.
void _mockClipboard(WidgetTester tester, String? Function() text) {
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    switch (call.method) {
      case 'Clipboard.hasStrings':
        return {'value': (text() ?? '').isNotEmpty};
      case 'Clipboard.getData':
        final t = text();
        return t == null ? null : {'text': t};
    }
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
}

Widget _app(Widget child) => MaterialApp(
  scaffoldMessengerKey: rootMessengerKey,
  home: Scaffold(body: Center(child: child)),
);

void main() {
  group('extractCode', () {
    test('6 hane: düz, boşluklu, etiketli, cümle içinde', () {
      expect(CodeInput.extractCode('123456', 6), '123456');
      expect(CodeInput.extractCode('123 456', 6), '123456');
      expect(CodeInput.extractCode(' 123 456\n', 6), '123456');
      expect(CodeInput.extractCode('Kod: 123456', 6), '123456');
      expect(CodeInput.extractCode('Kodun 482913, 10 dakika geçerli.', 6), '482913');
      expect(CodeInput.extractCode('482913 Son Dilim doğrulama kodun', 6), '482913');
    });

    test('4 hane', () {
      expect(CodeInput.extractCode('4821', 4), '4821');
      expect(CodeInput.extractCode('48 21', 4), '4821');
      expect(CodeInput.extractCode('Teslim kodu: 4821', 4), '4821');
    });

    test('kod yoksa null', () {
      expect(CodeInput.extractCode(null, 6), isNull);
      expect(CodeInput.extractCode('', 6), isNull);
      expect(CodeInput.extractCode('merhaba', 6), isNull);
      expect(CodeInput.extractCode('12345', 6), isNull);
      expect(CodeInput.extractCode('1234567', 6), isNull);
      expect(CodeInput.extractCode('123456', 4), isNull);
    });
  });

  group('CodeInput', () {
    testWidgets('yapıştırılan metinden kod ayıklanır, kutular dolar, onCompleted çalışır', (tester) async {
      _mockClipboard(tester, () => null);
      final completed = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(CodeInput.six(controller: controller, onCompleted: completed.add)));

      await tester.enterText(find.byType(TextField), 'Kod: 123 456');
      await tester.pump();
      expect(controller.text, '123456');
      expect(completed, ['123456']);
      for (final d in '123456'.split('')) {
        expect(find.text(d), findsOneWidget);
      }
    });

    testWidgets('dolu alana yapıştırınca kod yenisiyle değişir', (tester) async {
      _mockClipboard(tester, () => null);
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(CodeInput.six(controller: controller)));

      await tester.enterText(find.byType(TextField), '12');
      await tester.enterText(find.byType(TextField), '12Kodun 654321');
      expect(controller.text, '654321');
    });

    testWidgets('tek tek yazma, sınır ve silme bozulmaz', (tester) async {
      _mockClipboard(tester, () => null);
      final completed = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(CodeInput.four(controller: controller, onCompleted: completed.add)));

      await tester.enterText(find.byType(TextField), '1');
      await tester.enterText(find.byType(TextField), '12');
      await tester.enterText(find.byType(TextField), '12a'); // rakam dışı düşer
      expect(controller.text, '12');
      await tester.enterText(find.byType(TextField), '1');
      expect(controller.text, '1');
      // Ortadaki kutuya dokunulsa da imleç sonda kalır; silme sondan.
      await tester.enterText(find.byType(TextField), '123');
      controller.selection = const TextSelection.collapsed(offset: 1);
      expect(controller.selection.baseOffset, 3);
      await tester.enterText(find.byType(TextField), '1234');
      await tester.enterText(find.byType(TextField), '12345'); // 5. hane girmez
      expect(controller.text, '1234');
      expect(completed, ['1234']);
    });

    testWidgets('"Panodan yapıştır" panodaki kodu doldurur', (tester) async {
      String? clip = 'Son Dilim doğrulama kodun: 482 913';
      _mockClipboard(tester, () => clip);
      final completed = <String>[];
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(CodeInput.six(controller: controller, onCompleted: completed.add)));
      await tester.pumpAndSettle();

      final button = find.widgetWithText(TextButton, 'Panodan yapıştır');
      expect(tester.widget<TextButton>(button).onPressed, isNotNull);
      await tester.tap(button);
      await tester.pump();
      expect(controller.text, '482913');
      expect(completed, ['482913']);

      // Panoda kod yoksa alan değişmez, kullanıcıya söylenir.
      clip = 'merhaba';
      controller.clear();
      await tester.tap(button);
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(find.text('Panoda 6 haneli kod bulunamadı.'), findsOneWidget);
    });

    testWidgets('pano boşsa buton pasif; pasteButton: false ise yok', (tester) async {
      _mockClipboard(tester, () => null);
      await tester.pumpWidget(_app(const CodeInput.six()));
      await tester.pumpAndSettle();
      expect(tester.widget<TextButton>(find.widgetWithText(TextButton, 'Panodan yapıştır')).onPressed, isNull);

      await tester.pumpWidget(_app(const CodeInput.four(pasteButton: false)));
      await tester.pumpAndSettle();
      expect(find.text('Panodan yapıştır'), findsNothing);
    });

    testWidgets('uzun basınca sistem "Yapıştır" menüsü çıkar ve kodu yazar', (tester) async {
      _mockClipboard(tester, () => 'Kod: 777888');
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(CodeInput.six(controller: controller, pasteButton: false)));
      await tester.pumpAndSettle();

      // İlk kutunun üstüne uzun bas (ortadaki saydam imleç tutamacına değil).
      await tester.longPressAt(tester.getTopLeft(find.byType(TextField)) + const Offset(12, 12));
      await tester.pumpAndSettle();
      expect(find.text('Paste'), findsOneWidget);
      await tester.tap(find.text('Paste'));
      await tester.pumpAndSettle();
      expect(controller.text, '777888');
    });
  });
}
