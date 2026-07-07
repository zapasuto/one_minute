import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/utils/duration_formatter.dart';

void main() {
  group('formatMonthlyExceededDuration', () {
    test('42秒', () {
      expect(formatMonthlyExceededDuration(const Duration(seconds: 42)), '42秒');
    });

    test('1分', () {
      expect(formatMonthlyExceededDuration(const Duration(minutes: 1)), '1分');
    });

    test('1分5秒', () {
      expect(
        formatMonthlyExceededDuration(const Duration(minutes: 1, seconds: 5)),
        '1分5秒',
      );
    });

    test('5分40秒', () {
      expect(
        formatMonthlyExceededDuration(const Duration(minutes: 5, seconds: 40)),
        '5分40秒',
      );
    });

    test('1時間', () {
      expect(formatMonthlyExceededDuration(const Duration(hours: 1)), '1時間');
    });

    test('1時間2分30秒は秒を表示しない', () {
      expect(
        formatMonthlyExceededDuration(
          const Duration(hours: 1, minutes: 2, seconds: 30),
        ),
        '1時間2分',
      );
    });

    test('6時間42分', () {
      expect(
        formatMonthlyExceededDuration(const Duration(hours: 6, minutes: 42)),
        '6時間42分',
      );
    });
  });
}
