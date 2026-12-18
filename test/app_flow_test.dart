import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:matching_application/api/openjung_client.dart';
import 'package:matching_application/main.dart';
import 'package:matching_application/models/personality.dart';
import 'package:matching_application/state/providers.dart';
import 'package:matching_application/talk/talk_config.dart';
import 'package:matching_application/talk/talk_providers.dart';
import 'package:material_ui/material_ui.dart';

import 'openjung_test.dart' show fakeQuestions;

/// 画面の流れのテスト：ようこそ → ニックネーム → 診断32問 → 結果 → ホーム → 一覧
/// 診断の API は通信せず、エラーを返すようにして「予備の採点」を通す。
void main() {
  testWidgets('診断から一覧まで進める', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final offlineClient = OpenJungClient(
      client: MockClient((_) async => http.Response('offline', 503)),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          openJungClientProvider.overrideWithValue(offlineClient),
          questionsProvider.overrideWith((ref) async => fakeQuestions()),
          // 待機人数の入れ替えタイマーを止める（テスト終了時にタイマーを残さない）
          talkConfigProvider.overrideWithValue(const TalkConfig(poolRefreshInterval: null)),
        ],
        child: const SoulmatchApp(),
      ),
    );
    await tester.pumpAndSettle();

    // ようこそ
    expect(find.text('性格から始まり、顔はあとから。'), findsOneWidget);
    await tester.tap(find.text('はじめる'));
    await tester.pumpAndSettle();

    // ニックネーム（未入力ならエラー）
    await tester.tap(find.text('性格診断へ進む'));
    await tester.pumpAndSettle();
    expect(find.text('ニックネームを入力してください'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'てすと');
    await tester.tap(find.text('性格診断へ進む'));
    await tester.pumpAndSettle();

    // 診断：すべて「5（右に強く当てはまる）」→ INTP
    for (var i = 1; i <= 32; i++) {
      expect(find.text('$i / 32'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('answer_5')));
      await tester.pumpAndSettle();
    }

    // 結果
    expect(find.text('診断結果'), findsOneWidget);
    expect(find.text('INTP'), findsWidgets);
    expect(find.textContaining('アプリ内で採点しました'), findsOneWidget);
    expect(find.text('1位 双対関係'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('ホームへ'), 300);
    await tester.tap(find.text('ホームへ'));
    await tester.pumpAndSettle();

    // ホーム → 一覧（INTP の1位は ESFP）
    expect(find.text('てすと'), findsOneWidget);
    await tester.tap(find.text('相性の良い人を見る（1〜5位）'));
    await tester.pumpAndSettle();
    expect(find.text('相性の良い人'), findsOneWidget);
    expect(find.text('ESFP'), findsWidgets);
    expect(find.text('1位 双対関係'), findsOneWidget);
  });

  test('Dimension の左右の文字', () {
    expect(Dimension.tf.low, 'F');
    expect(Dimension.tf.high, 'T');
  });
}
