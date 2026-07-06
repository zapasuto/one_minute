import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/main.dart';

void main() {
  testWidgets('開始前の画面を表示する', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('英語'), findsOneWidget);
    expect(find.text('1:00'), findsOneWidget);
    expect(find.text('1分だけ。'), findsOneWidget);
    expect(find.text('はじめる'), findsOneWidget);
  });
}
