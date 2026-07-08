class PrivacyPolicySection {
  const PrivacyPolicySection({
    required this.heading,
    required this.paragraphs,
    this.bullets = const [],
  });

  final String heading;
  final List<String> paragraphs;
  final List<String> bullets;
}

class PrivacyPolicyContent {
  const PrivacyPolicyContent._();

  static const appName = '1分だけ！';
  static const title = 'プライバシーポリシー';
  static const contactEmail = 'zapasuto@gmail.com';
  static const effectiveDate = '2026年7月8日';
  static const publicUrl =
      'https://zapasuto.github.io/one_minute/privacy-policy.html';
  static final publicUri = Uri.parse(publicUrl);

  static const intro = '「1分だけ！」（以下「本アプリ」）は、利用者のプライバシーを大切にします。';

  static const sections = [
    PrivacyPolicySection(
      heading: '1. 本アプリが端末内に保存する情報',
      paragraphs: ['本アプリは、機能を提供するために、次の情報を端末内に保存します。'],
      bullets: ['活動名', 'Sessionの開始・終了日時', '通知のON/OFF', '通知時刻'],
    ),
    PrivacyPolicySection(
      heading: '2. 情報の収集と外部送信',
      paragraphs: [
        '本アプリの機能として、保存したアプリデータを運営者のサーバー、広告サービス、アクセス解析サービス、クラッシュ解析サービスへ送信しません。',
        '本アプリは、アカウント、広告、アクセス解析、クラッシュ解析、クラウド同期を現在使用していません。',
      ],
    ),
    PrivacyPolicySection(
      heading: '3. 端末OSのバックアップ・端末移行',
      paragraphs: [
        '端末OSのバックアップや端末移行機能が有効な場合、OS提供者の仕組みにより、本アプリのデータがバックアップまたは転送される場合があります。',
        '本アプリの運営者は、そのOSバックアップデータへアクセスしません。',
      ],
    ),
    PrivacyPolicySection(
      heading: '4. 通知',
      paragraphs: [
        '本アプリは、ローカル通知を使用します。',
        '通知の許可は、利用者が通知をONにした場合にのみ求めます。',
        '通知のON/OFFと通知時刻は端末内に保存されます。',
      ],
    ),
    PrivacyPolicySection(
      heading: '5. お問い合わせ',
      paragraphs: [
        '利用者がzapasuto@gmail.comへ自らメールを送信した場合、メールアドレスや本文など、利用者自身が送信した情報を問い合わせ対応に必要な範囲で利用します。',
        'これは本アプリが自動的に収集する情報ではありません。',
      ],
    ),
    PrivacyPolicySection(
      heading: '6. データの保持と削除',
      paragraphs: [
        '端末内に保存されたアプリデータは、利用者が本アプリを利用している間、端末内に保持されます。',
        'アプリ削除などによる端末上のデータ削除は、端末OSの設定や仕組みに従います。',
        'OSバックアップ上のコピーについても、端末OSの設定や仕組みに従います。',
        '本アプリにはアカウントや運営者側のユーザーデータベースはありません。',
      ],
    ),
    PrivacyPolicySection(
      heading: '7. 本ポリシーの変更',
      paragraphs: ['本ポリシーは変更される場合があります。', '変更内容は、公開用のプライバシーポリシーページへ反映します。'],
    ),
    PrivacyPolicySection(
      heading: '8. お問い合わせ先',
      paragraphs: ['1分だけ！', 'zapasuto@gmail.com', '制定日: 2026年7月8日'],
    ),
  ];
}
