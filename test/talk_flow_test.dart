import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matching_application/models/dummy_user.dart';
import 'package:matching_application/models/personality.dart';
import 'package:matching_application/screens/home_screen.dart';
import 'package:matching_application/state/providers.dart';
import 'package:matching_application/talk/bot_partner.dart';
import 'package:matching_application/talk/talk_config.dart';
import 'package:matching_application/talk/talk_providers.dart';
import 'package:matching_application/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// いつも 0 を返す乱数（ボットは必ず「また話したい」を選ぶ）。
class _ZeroRandom implements Random {
  @override
  double nextDouble() => 0;
  @override
  int nextInt(int max) => 0;
  @override
  bool nextBool() => true;
}

class _FixedPool extends WaitingPoolNotifier {
  _FixedPool(this.users);
  final List<DummyUser> users;
  @override
  List<DummyUser> build() => users;
}

const _esfj = DummyUser(
  id: 'u_esfj',
  nickname: 'みかん',
  type: 'ESFJ', // INTJ の 1位（双対）
  bio: 'テスト用',
  percentages: {'E': 70, 'I': 30, 'S': 60, 'N': 40, 'F': 65, 'T': 35, 'J': 70, 'P': 30},
  botReplies: ['いいですね！'],
);

const _testConfig = TalkConfig(
  waitTimeout: Duration(seconds: 60),
  talkDuration: Duration(minutes: 2),
  lastMinuteWarning: Duration(minutes: 1),
  silenceHint: Duration(seconds: 60),
  botReplyDelay: Duration(seconds: 1),
  matchCheckInterval: Duration(seconds: 1),
  poolRefreshInterval: null,
);

Future<ProviderContainer> _pumpHome(WidgetTester tester, List<DummyUser> pool) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    overrides: [
      talkConfigProvider.overrideWithValue(_testConfig),
      randomProvider.overrideWithValue(_ZeroRandom()),
      waitingPoolProvider.overrideWith(() => _FixedPool(pool)),
    ],
  );
  addTearDown(container.dispose);
  container.read(profileProvider.notifier).save(const Profile(nickname: 'てすと'));
  container.read(resultProvider.notifier).save(const PersonalityResult(
        type: 'INTJ',
        scores: {'EI': 30, 'SN': 30, 'TF': 30, 'JP': 18},
        percentages: {'E': 31, 'I': 69, 'S': 31, 'N': 69, 'F': 31, 'T': 69, 'J': 69, 'P': 31},
      ));
  // 同梱データを先に読み込んでおく
  await tester.runAsync(() async {
    await container.read(compatibilityProvider.future);
    await container.read(dummyUsersProvider.future);
    await container.read(topicsProvider.future);
    await container.read(matcherProvider.future);
  });

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(theme: AppTheme.light(), home: const HomeScreen()),
    ),
  );
  await tester.pump();
  return container;
}

/// 画面遷移の直後は、新しい画面が1フレームだけ非表示で描画されるため、もう1フレーム進める。
Future<void> _settleRoute(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

Future<void> _seconds(WidgetTester tester, int n) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(seconds: 1));
  }
}

void main() {
  testWidgets('自動マッチング → お試しトーク → お題 → 時間切れ → アンケート → マッチ成立', (tester) async {
    final container = await _pumpHome(tester, [_esfj]);

    expect(find.text('いま待っている人：1 人'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('auto_match_button')));
    await _settleRoute(tester);
    expect(find.text('相性の良い人を探しています…'), findsOneWidget);

    // 1秒後に相手が見つかり、お試しトークへ
    await _seconds(tester, 2);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('みかん'), findsWidgets);
    expect(find.text('1位 双対関係'), findsOneWidget);
    expect(find.textContaining('話題に困ったら 💡 お題ボタンを使ってね'), findsOneWidget);

    // ボットのあいさつ
    await _seconds(tester, 1);
    expect(find.textContaining('はじめまして、みかんです'), findsOneWidget);

    // メッセージを送ると、ボットが返事をする
    await tester.enterText(find.byType(TextField), 'こんにちは！');
    await tester.tap(find.byTooltip('送信'));
    await tester.pump();
    expect(find.text('こんにちは！'), findsOneWidget);
    await _seconds(tester, 1);
    expect(find.text('いいですね！'), findsOneWidget);

    // 60秒だれも話さないと、お題ボタンが光る（アニメーションが動き出す）
    expect(tester.hasRunningAnimations, isFalse);
    await _seconds(tester, 61);
    expect(tester.hasRunningAnimations, isTrue);
    expect(find.text('⏰ あと1分です'), findsOneWidget); // 残り1分の案内（入力欄をふさがない）

    // お題ボタン → 双対関係のお題が3枚 → 1枚選ぶとチャットに送られる
    await tester.tap(find.byKey(const ValueKey('topic_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('💡 お題を選んで送る'), findsOneWidget);
    final container0 = container.read(topicsProvider).value!;
    final dualTopics = container0['dual']!;
    final cards = find.descendant(of: find.byType(ListTile), matching: find.byType(Text));
    final shown = [
      for (final e in cards.evaluate()) (e.widget as Text).data!,
    ].where(dualTopics.contains).toList();
    expect(shown, hasLength(3)); // 双対関係のお題が3枚

    // 引き直すと、別のお題が出る
    await tester.tap(find.text('引き直す'));
    await tester.pump();
    final reShown = [
      for (final e in cards.evaluate()) (e.widget as Text).data!,
    ].where(dualTopics.contains).toList();
    expect(reShown, hasLength(3));
    expect(reShown, isNot(equals(shown)));

    await tester.tap(find.text(reShown.first));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('${BotPartner.topicPrefix}${reShown.first}'), findsOneWidget);

    // 時間切れ → アンケート
    await _seconds(tester, 60);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('アンケート'), findsOneWidget);
    expect(find.textContaining('時間になりました'), findsOneWidget);

    // 回答（★4・★5・はい）→ ボットも「はい」→ マッチ成立
    final submit = find.widgetWithText(FilledButton, '回答する');
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);
    await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('stars_compat')), matching: find.byKey(const ValueKey('star_4'))));
    await tester.tap(find.descendant(
        of: find.byKey(const ValueKey('stars_enjoy')), matching: find.byKey(const ValueKey('star_5'))));
    await tester.tap(find.text('はい'));
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('マッチ成立！🎉'), findsOneWidget);

    final history = container.read(talkHistoryProvider);
    expect(history, hasLength(1));
    expect(history.single.myMessageCount, 2);
    expect(history.single.survey.compatibility, 4);
    expect(history.single.matched, isTrue);

    // ホームに「マッチした人」が出る
    await tester.tap(find.text('ホームへ'));
    await tester.pumpAndSettle();
    expect(find.text('マッチした人'), findsOneWidget);
    expect(find.text('ESFJ・1位 双対関係'), findsOneWidget);
  });

  testWidgets('トーク中にブロックすると、ホームに戻り一覧からも外れる', (tester) async {
    final container = await _pumpHome(tester, [_esfj]);
    await tester.tap(find.byKey(const ValueKey('auto_match_button')));
    await _settleRoute(tester);
    await _seconds(tester, 2);
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.byTooltip('メニュー'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ブロックする'));
    await tester.pumpAndSettle();
    expect(find.text('みかんさんをブロックしますか？'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'ブロックする'));
    await tester.pumpAndSettle();

    expect(find.text('みかんさんをブロックしました'), findsOneWidget);
    expect(find.byKey(const ValueKey('auto_match_button')), findsOneWidget);
    expect(container.read(blockedProvider), contains('u_esfj'));
    expect(container.read(talkHistoryProvider), isEmpty); // アンケートなし

    // ブロックした人とは、もうマッチしない
    await tester.tap(find.byKey(const ValueKey('auto_match_button')));
    await _seconds(tester, 61);
    expect(find.text('今は相手がいません'), findsOneWidget);
    await tester.tap(find.text('ホームに戻る'));
    await tester.pumpAndSettle();
  });

  testWidgets('6位以下の人しか待っていなければ、60秒で「今は相手がいません」', (tester) async {
    const estj = DummyUser(id: 'x', nickname: 'x', type: 'ESTJ', bio: '', percentages: {}); // INTJ の6位
    await _pumpHome(tester, [estj]);
    await tester.tap(find.byKey(const ValueKey('auto_match_button')));
    await _settleRoute(tester);
    await _seconds(tester, 30);
    expect(find.text('相性の良い人を探しています…'), findsOneWidget);
    expect(find.text('あと 30 秒'), findsOneWidget);
    await _seconds(tester, 31);
    expect(find.text('今は相手がいません'), findsOneWidget);
    await tester.tap(find.text('ホームに戻る'));
    await tester.pumpAndSettle();
  });

  group('BotPartner', () {
    test('返事を順番に返す・お題には反応する', () {
      final bot = BotPartner(const DummyUser(
        id: 'b', nickname: 'ぼっと', type: 'ENFP', bio: '', percentages: {},
        botReplies: ['A', 'B'],
      ));
      expect(bot.greeting(), contains('ぼっと'));
      expect(bot.replyTo('やあ'), 'A');
      expect(bot.replyTo('${BotPartner.topicPrefix}テスト'), contains('いいお題ですね'));
      expect(bot.replyTo('またね'), 'A');
    });

    test('一言も話さなければ「また話したい」を選ばない', () {
      final bot = BotPartner(_esfj, random: _ZeroRandom());
      expect(bot.wantsToTalkAgain(rank: 1, userMessageCount: 0), isFalse);
      expect(bot.wantsToTalkAgain(rank: 1, userMessageCount: 3), isTrue);
    });
  });
}
