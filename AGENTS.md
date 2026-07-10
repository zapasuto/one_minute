# AGENTS.md

このファイルは、このリポジトリ全体で作業するCodexエージェント向けの開発規約である。
ユーザーから明示的な方針変更がない限り、ここに記載したプロダクト思想、データの意味、処理順序、禁止事項を守ること。

## アプリ概要

- アプリ名は「1分だけ！」。
- Flutter / Dart製のAndroid・iOS向けアプリ。
- 現在はログイン、アカウント、サーバーを使用しないローカルアプリ。
- 一般的な習慣管理アプリではない。
- 中心目的は「継続を管理すること」ではなく、「始められない人が行動を始める瞬間を助けること」。
- ユーザーとの約束は「1分後には、やめていい」。最初から長時間の努力を要求しない。

## 正式platform identifier

- Android applicationIdは`com.zapasuto.oneminute`。
- Android namespaceは`com.zapasuto.oneminute`。
- iOS Bundle Identifierは`com.zapasuto.oneminute`。
- これらはプロダクトオーナー決定済みの正式値であり、独断で変更しない。

## Privacy / Support contact

- Privacy / Support contactは`zapasuto@gmail.com`。
- Privacy Policyの記載はcurrent production data flowとplatform backup behaviorに一致させる。
- Public Privacy Policy URLは`https://zapasuto.github.io/one_minute/privacy-policy.html`。
- Public Privacy Policy URLは正式決定済みの値であり、独断で変更しない。
- 公開用Privacy Policyを開く導線は外部ブラウザを使用し、アプリ内のlocal Privacy Policy本文も維持する。

## プロダクトの中心思想

- 1分行えば完全な成功として扱う。
- 1分を超えた継続を強制しない。
- 60秒到達後に「続けますか？」「もう少し頑張りますか？」と質問しない。
- 60秒到達後はタイマーを止めず、自動的に「1分の先」のcount-upへ移る。
- ユーザーが自分で「終了」を押すまで実経過時間を記録する。
- 始められた事実を肯定し、できなかった日を責めない。
- 未実施日は空白として扱い、達成した日だけを静かに残す。
- 連続日数より、数日休んだ後でも再び始められることを大切にする。
- ユーザー入力と判断要求を極力減らし、静かでシンプルなUIを保つ。

## 絶対に守るUX禁止事項

以下を実装・表示してはいけない。

- missed dayへの×表示
- 「失敗」という表示
- 「未達成」を否定的ステータスとして見せること
- 空のチェックボックスで未実施を示すこと
- streakをヒーローUIにすること
- 「○日連続！」を中心的報酬にすること
- ランキング
- SNS機能
- coin
- gacha
- level
- XP
- AI chat
- 長文日記
- 1日1回制限
- 今日達成済みであることを理由に「はじめる」を無効化すること
- 過剰なゲーミフィケーション
- 不安や罪悪感を利用する通知文言
- 一般的な習慣化アプリへの無断の方向転換

未実施日は何も付けない。達成した日だけに静かな肯定表現を置く。

## 現在のコード構成と責務

### Models

- `lib/models/activity.dart`
  - `Activity`は現在1件の活動を表す。
  - 保持値は`id`、`name`、`createdAt`、`updatedAt`、`isActive`。
  - 保存・集計・UI責務を持たない。
- `lib/models/session.dart`
  - `Session`は1回の活動を表す。
  - 保持値は`id`、`activityId`、`startedAt`、`endedAt`。
  - `elapsedDuration()`、`hasCompletedOneMinute()`、`exceededDuration()`、`recordDate`が時間と日付の意味を定義する。
- `lib/models/notification_settings.dart`
  - 1日1回の通知について`enabled`、`hour`、`minute`だけを保持する。
  - 未保存時はOFF、初期候補時刻は21:00。

### Screens

- `lib/screens/activity_edit_screen.dart`
  - Activityの初回作成と活動名変更を兼用する。
  - 入力値を`trim()`し、空なら保存しない。
  - Activity保存完了後だけ`TimerScreen`へ進む。
  - Activity名変更時も達成日Setと各保存コールバックを次画面へ引き継ぐ。
- `lib/screens/timer_screen.dart`
  - ready、60秒未満のrunning、60秒以上のrunning、resultを表示する。
  - `Timer.periodic`は200ms周期のUI再描画にだけ使う。
  - 実時間、保存、終了順序、即時達成日反映の既存仕様を維持する。

### Services

- `lib/services/activity_storage.dart`
  - `SharedPreferencesAsync`で現在のActivity 1件を保存・復元する。
- `lib/services/running_session_storage.dart`
  - `SharedPreferencesAsync`で現在実行中のSession 1件を保存・復元・削除する。
  - 保存するのは`id`、`activityId`、`startedAt`だけ。
- `lib/services/session_history_storage.dart`
  - `sqflite`で終了済みSession履歴を保存・読み込む。
  - DBは`one_minute.db`、version 1、テーブルは`sessions`。
  - カラムは`id`、`activity_id`、`started_at`、`ended_at`。
  - 同一IDのretryは`ConflictAlgorithm.replace`で重複行にしない。
- `lib/services/session_summary.dart`
  - Session集合から派生情報を計算する純粋な集計処理。
  - `SessionSummary.completedOneMinuteDates()`が1分達成日のSetを導出する。
  - `SessionSummary.comebackDates()`が終了済みSessionの活動日から履歴上の復帰日Setを導出する。
  - `SessionSummary.isComeback()`が終了済みSessionの活動日から復帰状態を導出する。
  - `SessionSummary.monthlyExceededDuration()`が対象月の「1分の先」を導出する。
  - 永続化やUI責務を持たない。
- `lib/services/notification_settings_storage.dart`
  - `SharedPreferencesAsync`で通知のON/OFFと時刻を1件の値として保存・復元する。
  - 不完全または不正な保存値はOFF・21:00へ安全に戻す。
- `lib/services/notification_service.dart`
  - 通知pluginの初期化、permission要求、1件の日次予約、取消を担当する。
  - Session、Activity、集計、UI文言の判断責務を持たない。

### Widgets

- `lib/widgets/recent_completion_stamps.dart`
  - 導出済み`completedOneMinuteDates`、`comebackDates`と外から渡された`today`を表示するだけ。
  - Widget内部で`DateTime.now()`を呼ばない。
  - 今日を含む直近7日を古い日から新しい日の順に表示する。

### App startup

- `lib/main.dart`はFlutter初期化後、Activity、running Session、終了済みSession履歴の順に読み込む。
- 終了済み履歴は`SessionSummary.completedOneMinuteDates()`で達成日Setへ変換する。
- 終了済み履歴は`SessionSummary.comebackDates()`で復帰日Setへ変換する。
- 同じ終了済み履歴と外から渡したtodayから`SessionSummary.isComeback()`で復帰状態を導出する。
- 同じ終了済み履歴から対象月の「1分の先」を導出する。
- 保存済み通知設定を読み込み、ONの場合だけpermissionを要求せず日次予約を再同期する。
- 通知初期化・再同期失敗をSession履歴やTimer起動へ波及させない。
- DB読み込みエラーを空履歴に変換せず、そのまま伝播させる。
- Activityが存在しない、または`isActive == false`なら`ActivityEditScreen`を表示する。
- 有効なActivityがあれば`TimerScreen`を表示し、Activity IDが一致するrunning Sessionだけを復元する。

## Sessionの絶対ルール

- 59秒は1分達成ではない。
- 60秒ちょうどで1分達成。
- 60秒を超えても1分達成。
- 実経過時間は`startedAt`と現在日時、または`endedAt`との差から計算する。
- tick数を加減算して経過時間の真実にしてはいけない。
- `Timer.periodic`はUI再描画のきっかけだけ。
- running Sessionは`endedAt == null`。
- 終了済みSessionは`endedAt != null`。
- `exceededDuration`は`elapsedDuration - 60秒`で、負なら`Duration.zero`。
- `recordDate`は`startedAt`の年月日。
- 23:59開始、翌日終了でも開始日の記録にする。
- 1分達成状態は終了済みSession履歴から導出する。
- `completed` flagを`Session`へ追加しない。
- `todayCompleted`を永続化しない。
- stamp状態を永続化しない。
- streak値を永続化しない。
- 判定には既存の`Session.hasCompletedOneMinute()`と`Session.recordDate`を再利用する。
- 同じ60秒判定や日付判定を別の場所へ重複実装しない。

## 永続化ルール

現在の保存先を理由なく変更しない。

| 対象 | 保存先 | 保存内容 |
| --- | --- | --- |
| Activity | `SharedPreferencesAsync` | 現在のActivity 1件 |
| running Session | `SharedPreferencesAsync` | `id`、`activityId`、`startedAt` |
| completed Session history | SQLite / `sqflite` | `id`、`activity_id`、`started_at`、`ended_at` |
| completed dates | 永続化しない | 履歴から`SessionSummary.completedOneMinuteDates()`で導出 |
| comeback dates | 永続化しない | 履歴から`SessionSummary.comebackDates()`で導出 |
| monthly exceeded duration | 永続化しない | 履歴から`SessionSummary.monthlyExceededDuration()`で導出 |
| 直近7日スタンプ | 永続化しない | `completedOneMinuteDates`と`comebackDates`を表示するだけ |
| 「これまで」calendar state | 永続化しない | 終了済みSession履歴から月・日ごとの表示状態を導出 |
| notification settings | `SharedPreferencesAsync` | `enabled`、`hour`、`minute` |

- 達成フラグ、today状態、stamp状態、streak値を別途保存しない。
- SQLite読み込みエラーを勝手に空履歴へ変換しない。
- 「履歴0件」と「DB読み込み失敗」を同じ扱いにしない。
- UI Widgetへ永続化責務を持たせない。
- StorageへUI責務や集計責務を持たせない。

## Session開始処理の固定順序

1. `DateTime.now()`を1回取得する。
2. 同じ`now`を`startedAt`に使用する。
3. IDを`session-${now.microsecondsSinceEpoch}`で作る。
4. running Sessionを永続化する。
5. 保存成功後だけ画面上のrunning状態へ移る。
6. その後にUI更新用`Timer.periodic`を開始する。
7. 保存失敗時はready状態を維持し、再試行できるようにする。

開始処理中は二重操作を防ぐ。復元SessionのIDや`startedAt`を作り直さない。

## Session終了処理の固定順序

1. 「終了」押下直後に`endedAt`を1回取得する。
2. 同じrunning Sessionの`id`、`activityId`、`startedAt`でended Sessionを構築する。
3. ended Sessionをcompleted Session historyへ保存する。
4. running Session保存を削除する。
5. 両方成功した場合だけresult状態へ移る。
6. 1分以上なら`endedSession.recordDate`をローカル達成日Setへ追加する。
7. `recordDate`が表示対象月なら`endedSession.exceededDuration(endedAt)`をローカル月間値へ加える。
8. 履歴保存失敗時はrunning Sessionを削除しない。
9. running Session削除失敗時もrunning状態を維持する。
10. 失敗時はUI更新を再開し、同じSession IDでretryできるようにする。

終了処理の順番を理由なく変更しない。保存や削除にかかった時間を活動時間へ加算しない。

## 現在のUI仕様

### Ready: 今日未達成

- Activity名
- 復帰状態の場合だけ「おかえり。」
- `1:00`
- 「1分だけ。」
- 「はじめる」
- 直近7日のスタンプ
- 0秒より大きい場合だけ、今月の「1分の先」を示す補助文

### Ready: 今日達成済み

- Activity名
- 復帰状態の場合だけ「おかえり。」
- 「今日の1分は、もうできてる。」
- `1:00`
- 「もう1分だけ。」
- 「はじめる」
- 直近7日のスタンプ
- 0秒より大きい場合だけ、今月の「1分の先」を示す補助文

今日達成済みでも「はじめる」を有効に保つ。

### Ready secondary navigation

- readyのprimary actionは「はじめる」。
- secondary navigationはready右上のmore/menu iconから開く。
- iconの意味とtooltipは「メニュー」。
- mixed secondary hubなのでgear/settings metaphorは使わない。
- ready本文に「活動を変更」「通知を設定」「このアプリについて」のdirect actionを表示しない。
- menu iconはrunningとresultには表示しない。
- Menu screenの項目順は「これまで」「活動」「通知」「このアプリについて」。
- Menuは既存のHistory、Activity edit、Notification settings、About flowを開く。
- Activity editの保存責務は既存Activity edit flowだけが持ち、MenuやTimerScreenで重複保存しない。
- Activity名変更はMenuとreadyへ即時反映する。

### Motion / navigation animation

- 通常のapp内screen navigationは`MaterialPageRoute`によるplatform標準Material transitionを使う。
- bounce、scale、decorativeなcustom page transitionを追加しない。
- TimerScreen内の大きなview phase変更だけ、短いfade-only motionで柔らかく切り替える。
- Timerのelapsed tickや表示秒数の更新ではmotionを再発火させない。
- motionはSession開始、終了、保存、削除、rollbackの順序やtimingを遅延・変更しない。
- TimerScreenのcustom motionはplatformの`disableAnimations`設定を尊重する。
- Historyの月切り替えはcustom animationを追加せず、通常のrebuildのままにする。
- motion ruleとしてhapticsやsoundを追加しない。

### Running: 60秒未満

- Activity名
- 実経過時間から求めた残り時間
- 「あとX秒。」
- 「終了」

### Running: 60秒以上

- ✓
- 「今日の1分、達成。」
- `Session.exceededDuration()`による「1分の先」
- 「終了」

60秒到達時に確認Dialogを表示しない。自動でcount-up表示へ移る。

### Result: 1分以上

- 「今日は X分XX秒。」
- 「1分のつもりだったのにね。」
- 「おわる」

### Result: 1分未満

- 「今日は XX秒。」
- 「始められた。それで十分。」
- 「おわる」

visible UIへfailure wordingや罪悪感を誘う文言を追加しない。

## 直近7日スタンプの固定仕様

- 今日を含む直近7日だけ。
- 古い日から新しい日の順。
- 7日を横一列、均等幅で表示する。
- 曜日は日本語1文字の「月 火 水 木 金 土 日」。
- 達成日のみ、Themeの`colorScheme`を使った丸い✓を表示する。
- 1分達成日かつ復帰日なら、同じ丸い形で控えめなMaterialのreplay iconを表示する。
- 復帰日でも1分未達成なら空白のままにする。
- 表示優先順位は「未達成なら空白、通常達成なら✓、達成かつ復帰なら復帰スタンプ」。
- 未実施日は同じ大きさの空白にする。
- ×、空チェックボックス、「未達成」、streakを表示しない。
- `completedOneMinuteDates`を利用する。
- `today`は外から渡し、Widget内部で年月日に正規化する。
- Widget内部で`DateTime.now()`を使用しない。
- 日付またぎ判定をWidget側で再実装しない。
- `Session.recordDate`由来のSetを表示するだけにする。
- ready状態だけに表示し、runningとresultには表示しない。

## 復帰表示の固定仕様

- 復帰状態は終了済みSession履歴から導出し、永続化しない。
- `comeback` flag、`lastVisit`、連続日数を保存しない。
- 活動日は`Session.recordDate`を使い、同日の複数Sessionは1日として扱う。
- running Sessionは無視する。
- 1分未満の終了済みSessionも活動日として扱う。
- 復帰判定に`Session.hasCompletedOneMinute()`を使わない。
- todayより前の最後の活動日を調べ、間に丸1日以上の空白日があれば復帰とする。
- 昨日が最後の活動日なら復帰ではなく、一昨日以前なら復帰。
- 履歴0件、running Sessionだけ、todayのSessionだけなら復帰ではない。
- 復帰時はready状態のActivity名付近へ通常のTextで「おかえり。」と表示する。
- 復帰スタンプは「復帰日」と「1分達成日」の積集合だけに表示し、状態を永続化しない。
- 復帰しただけ、または復帰日に1分未満で終了しただけでは復帰スタンプを表示しない。
- Dialog、アニメーション、祝福演出を追加しない。
- runningとresultには表示しない。
- Activity編集経由でも導出済み復帰状態を引き継ぐ。

## 月間「1分の先」の固定仕様

- 総活動時間ではなく、各終了済みSessionの`Session.exceededDuration(endedAt)`だけを合計する。
- 60秒以下は0秒。60秒を超えた部分だけを合計する。
- running Sessionは無視する。
- 月の所属は`Session.recordDate`のyearとmonthで判定し、終了月を使わない。
- 集計値を永続化せず、SQLiteの終了済みSession履歴から導出する。
- ready状態だけに補助文として表示し、runningとresultには表示しない。
- 合計が1秒未満なら表示しない。
- 履歴保存とrunning Session削除の両方が成功した後だけ、対象月のローカル値へ即時加算する。
- Activity編集経由でも対象月と月間値を引き継ぐ。
- 過去月切り替え、目標、グラフ、ランキング等を同時に追加しない。

## 「これまで」月間calendarの固定仕様

- 「これまで」は過去の活動を責めずに静かに振り返るための月間calendar機能名。
- calendar stateは終了済みSession履歴から導出し、専用の永続化を追加しない。
- running Sessionは無視する。
- 日付は`Session.recordDate`を使い、日付またぎSessionは開始日の記録にする。
- 1分未満の終了済みSessionは復帰判定上の活動日として扱うが、calendar上のvisible stampはblankにする。
- 1分達成日は通常stamp、1分達成かつ復帰日は復帰stampとして扱う。
- missed dayの×、失敗、未達成、completion rate、streak、missed countを表示しない。
- calendarの移動可能範囲は、最古の終了済みSessionの月から現在月まで。
- 履歴が空なら現在月だけを対象にする。
- future monthへ移動できる仕様にしない。
- future dateに異常な履歴があっても、達成・復帰stampとして表示しない。
- 月間「1分の先」は`SessionSummary.monthlyExceededDuration()`を再利用し、calendar側で同じ集計を重複実装しない。
- 画面タイトルは「これまで」。
- 月表示は`YYYY年M月`形式で、0埋めしない。
- 月間calendarは月曜始まりにする。
- 初期表示月は現在月にし、last viewed monthを保存しない。
- 前月・次月操作は最古の終了済みSession月から現在月までの範囲に制限する。
- blank dayは日付数字だけを表示し、dot、dash、empty checkbox等を追加しない。
- 「1分の先」の補助文は0秒なら表示せず、表示する場合は`「1分だけ」のつもりで、{時間}続けました。`を使う。
- 「これまで」画面はready右上のMenu screenから開く。

## ローカル通知の固定仕様

- 通知は初期OFF。初回起動時に勝手に有効化せず、permissionも要求しない。
- permissionはユーザーが通知をONにした操作時だけ要求する。
- 通知は固定IDの1件だけを、ユーザー指定時刻に毎日予約する。
- 通知本文は「1分後には、やめていい。」だけを使う。
- 不安、罪悪感、損失回避、streakを利用する通知文言を追加しない。
- 通知設定は`SharedPreferencesAsync`へ保存し、SQLiteやSession、Activityへ混ぜない。
- ONはpermission、予約、設定保存の順。保存失敗時は予約取消を試みる。
- OFFは予約取消、設定保存の順。保存失敗時は元の予約復元を試みる。
- 起動時再同期ではpermissionダイアログを表示せず、保存済み設定を書き換えない。
- 通知失敗をSession履歴、Timer、達成・復帰・月間集計へ波及させない。
- 通知設定への導線はready状態だけに表示し、runningとresultには表示しない。

## Git / Pull Request / CI workflow

### Feature development

- 新しいfeatureまたは独立した実装工程は、原則として`main`から`stage-*` branchを作成して実施する。
- feature workを`main`へ直接commitしない。
- branch上で実装、review、可能なlocal validationを行う。
- 作業単位が完了したら、指定されたbranchへ通常pushする。
- 通常workflowでforce pushを使用しない。
- rebaseやamendは、ユーザーの明示指示なしに行わない。

### Pull Request

- `stage-*` branchは`main`向けPull Requestで統合する。
- Pull Request作成後は、GitHub上のactual diffとchanged filesをreview対象とする。
- review修正は同じfeature branchへ追加commitし、通常pushする。
- review修正push後はPull RequestとGitHub Actions CIが更新される前提で確認する。
- mergeはユーザーの明示承認後だけ行う。
- Codexは独断でPull Requestをmergeしない。

### GitHub Actions CI

- 現在のCI workflowは`.github/workflows/flutter-ci.yml`である。
- CIは`flutter pub get`、`flutter analyze`、`flutter test`、`flutter build apk --debug`、`flutter build apk --release`、`flutter build appbundle --release`を検証する。
- 同じcommitについてCIがgreenの場合、これらはGitHub Actions結果を正式な自動検証結果として扱う。
- CIがgreenの同じcommitについて、人間へ毎回`flutter analyze`、`flutter test`、Android buildの再実行やlog copyを要求しない。
- Codexが実装中にlocal validationを実行できる場合は、必要に応じて実行してよい。
- Codex local環境制約でFlutter build等を実行できない場合、成功を推測してはいけない。未実行または失敗として正直に報告し、必要ならPull Request CI結果を待つ。
- CI failureを無視しない。scope外の環境変更で無理に通そうとせず、actual CI logを確認して原因を特定する。

### CIとmanual validationの境界

- green CIはstatic analysis、automated tests、Android debug build、Android release APK build、Android release App Bundle buildの自動検証である。
- green CIだけでは、実機上の見た目、animationの体感、tap feel、native notification firing、external browser launch、Android OS interaction、Google Play Console上の挙動を最終保証しない。
- manual validationは毎工程で機械的に要求しない。
- native、visual、subjectiveなriskがある工程だけ、Pixel 8 emulatorまたは実機でのmanual validationを検討する。

### Release artifact

- 現在のCIにおけるrelease APK / release App Bundle build成功は、Android release buildabilityのvalidationである。
- CI build artifactをGoogle Playへ提出する正式signed artifactとして扱わない。
- 正式なPlay upload keyとsigning設定はStage 19で扱う。
- Stage 19完了までは、CI artifactを正式提出物として扱わない。

## 開発エージェントの作業手順

実装依頼を受けたら、次の順番で作業する。

1. この`AGENTS.md`を読む。
2. `git status`を確認する。
3. 関連する既存コードとテストを調査する。
4. 現在の実装事実と既存の未コミット変更を把握する。
5. 指定工程のスコープと禁止事項を特定する。
6. 必要最小限の変更計画を立てる。
7. 指定範囲だけを実装する。
8. 変更に関係する境界条件を保護するテストを追加・更新する。
9. `git diff`をレビューし、無関係な変更がないか確認する。
10. `git diff --check`を実行する。
11. 可能なら`flutter analyze`を実行する。
12. 可能なら`flutter test`を実行する。
13. 実行結果、未実行、制約を正直に報告する。

Flutterを実行できなかった場合、成功を推測してはいけない。
このCodex環境ではGit PATH制約によりFlutterコマンドが失敗することがある。その場合は「実行できなかった」と明記する。
Dart解析成功を`flutter analyze`成功として報告してはいけない。
テストを実行していない場合、「テスト成功」と報告してはいけない。

## Git安全ルール

- Codexはユーザーの明示指示なしに`git commit`しない。
- Codexはユーザーの明示指示なしに`git push`しない。
- Codexは`git reset --hard`しない。
- Codexはユーザーの明示指示なしにforce push、rebase、amend、mergeを行わない。
- 既存変更を勝手に破棄、上書き、stashしない。
- 無関係な変更を混ぜない。
- ユーザー承認前に履歴を書き換えない。
- `git add`と`git commit`はユーザーの明示指示または承認後に行う。
- dirty worktreeでは既存差分をユーザーの変更として扱い、作業前後の差分を確認する。

## スコープ管理

- 工程で依頼されていない機能を先回り実装しない。
- 「将来必要そう」は実装理由にならない。
- 必要性を感じた場合は提案として報告し、実装は次工程の明示的な依頼まで待つ。
- 例えばスタンプ工程で、カレンダー、履歴画面、streak、復帰、月間集計、通知を同時に追加しない。
- 依存パッケージは指定または明確な必要性がない限り追加しない。
- 既存モデルやDB schemaの意味を工程外で変更しない。

## コード方針

- 既存モデルが定義する意味を優先する。
- 既存ヘルパーを再利用し、判定ロジックを重複させない。
- UI、永続化、集計の責務を混ぜない。
- 集計処理は可能な限り純粋関数にする。
- `DateTime.now()`を純粋集計処理や日時注入済みWidgetへ入れない。
- テスト可能性を維持する。
- 境界条件は固定`DateTime`でテストする。
- 不要なabstract class、Repository、DI container、Provider等を追加しない。
- 現在の小規模アプリへClean Architecture等の過剰設計を持ち込まない。
- YAGNIを優先する。

## テスト方針

変更内容に応じて、少なくとも次の境界を検討する。

- 59秒
- 60秒
- 60秒超
- running Session
- ended Session
- 同日重複
- 日付またぎ
- 月またぎ
- 永続化失敗
- retry
- 再起動復元
- 即時UI反映

すべての工程で全項目を追加する必要はない。変更に関係する境界だけを追加する。
既存テストを削除して通すこと、仕様に反して期待値を弱めることは禁止する。
実時間で60秒待つテストは避け、固定日時や十分過去の`startedAt`を使う。

現在のテストは以下の責務を含む。

- `test/models/session_test.dart`: 59/60/61秒、実行中・終了済み、日付またぎ。
- `test/services/session_summary_test.dart`: 達成日・復帰日・月間超過時間の導出、復帰判定、同日重複、日付またぎ、running除外。
- `test/utils/duration_formatter_test.dart`: 月間超過時間の秒・分・時間表記。
- `test/widgets/recent_completion_stamps_test.dart`: 直近7日の順序、月またぎ、通常・復帰スタンプ、否定表示なし。
- `test/widget_test.dart`: Activity、保存失敗、timer開始・終了、復元、履歴保存順序、即時達成反映等の画面連携。
- `test/services/notification_settings_storage_test.dart`: 通知設定の初期値、保存・復元、不正値。
- `test/services/notification_service_test.dart`: 固定通知、予約更新、取消、起動時再同期。
- `test/screens/notification_settings_screen_test.dart`: permission、ON/OFF、時刻変更、失敗時整合性。

## 現在MVP外の機能

ユーザーが明示的に方針変更するまで、以下を追加しない。

- login
- account
- server
- cloud sync
- ads
- payment
- AI chat
- SNS
- ranking
- coins
- gacha
- levels
- XP
- long diary

カレンダー、履歴画面、streak、連続日数、過去月切り替え、月間目標等も、個別工程として明示的に依頼されるまで実装しない。
