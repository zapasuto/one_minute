import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:one_minute/content/privacy_policy.dart';

void main() {
  String appPolicyText() {
    final buffer = StringBuffer()
      ..writeln(PrivacyPolicyContent.title)
      ..writeln(PrivacyPolicyContent.appName)
      ..writeln(PrivacyPolicyContent.contactEmail)
      ..writeln(PrivacyPolicyContent.effectiveDate)
      ..writeln(PrivacyPolicyContent.intro);

    for (final section in PrivacyPolicyContent.sections) {
      buffer.writeln(section.heading);
      for (final paragraph in section.paragraphs) {
        buffer.writeln(paragraph);
      }
      for (final bullet in section.bullets) {
        buffer.writeln(bullet);
      }
    }

    return buffer.toString();
  }

  group('Privacy Policy content', () {
    test('public Privacy Policy URLは正式URLと一致する', () {
      expect(
        PrivacyPolicyContent.publicUrl,
        'https://zapasuto.github.io/one_minute/privacy-policy.html',
      );
      expect(
        PrivacyPolicyContent.publicUri,
        Uri.parse('https://zapasuto.github.io/one_minute/privacy-policy.html'),
      );
    });

    test('app内Policyに重要な確定情報とprivacy claimを含める', () {
      final text = appPolicyText();

      expect(text, contains('1分だけ！'));
      expect(text, contains('プライバシーポリシー'));
      expect(text, contains('zapasuto@gmail.com'));
      expect(text, contains('2026年7月8日'));
      expect(text, contains('活動名'));
      expect(text, contains('Sessionの開始・終了日時'));
      expect(text, contains('通知のON/OFF'));
      expect(text, contains('通知時刻'));
      expect(text, contains('運営者のサーバー、広告サービス、アクセス解析サービス、クラッシュ解析サービスへ送信しません'));
      expect(text, contains('OS提供者の仕組みにより、本アプリのデータがバックアップまたは転送される場合があります'));
      expect(text, contains('本アプリの運営者は、そのOSバックアップデータへアクセスしません'));
      expect(text, contains('ローカル通知'));
      expect(text, contains('これは本アプリが自動的に収集する情報ではありません'));
      expect(text, contains('本アプリにはアカウントや運営者側のユーザーデータベースはありません'));
    });

    test('公開用HTML sourceとapp内Policyの主要claimが一致する', () {
      final appText = appPolicyText();
      final html = File('docs/privacy-policy.html').readAsStringSync();

      for (final expected in [
        '1分だけ！',
        'プライバシーポリシー',
        'zapasuto@gmail.com',
        '2026年7月8日',
        '活動名',
        'Sessionの開始・終了日時',
        '通知のON/OFF',
        '通知時刻',
        '運営者のサーバー、広告サービス、アクセス解析サービス、クラッシュ解析サービスへ送信しません',
        'OS提供者の仕組みにより、本アプリのデータがバックアップまたは転送される場合があります',
        '本アプリの運営者は、そのOSバックアップデータへアクセスしません',
        'ローカル通知',
        'これは本アプリが自動的に収集する情報ではありません',
        '本アプリにはアカウントや運営者側のユーザーデータベースはありません',
      ]) {
        expect(appText, contains(expected));
        expect(html, contains(expected));
      }
    });

    test('HTMLは静的で外部URLやtracking要素を含めない', () {
      final html = File('docs/privacy-policy.html').readAsStringSync();
      final lowerHtml = html.toLowerCase();

      expect(html, contains('<html lang="ja">'));
      expect(lowerHtml, contains('<meta charset="utf-8">'));
      expect(html, contains('<title>1分だけ！ プライバシーポリシー</title>'));
      expect(lowerHtml, contains('name="viewport"'));
      expect(lowerHtml, isNot(contains('<script')));
      expect(lowerHtml, isNot(contains('analytics')));
      expect(lowerHtml, isNot(contains('tracking')));
      expect(lowerHtml, isNot(contains('<form')));
      expect(lowerHtml, isNot(contains('<img')));
      expect(lowerHtml, isNot(contains('http://')));
      expect(lowerHtml, isNot(contains('https://')));
    });
  });
}
