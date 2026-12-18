/// お試しトークの時間設定（PoC仕様書 v0.4）。
///
/// 動作確認を早く回したいときは、起動時に
/// `--dart-define=DEMO_FAST=true` を付けると短い時間になる。
class TalkConfig {
  const TalkConfig({
    this.waitTimeout = const Duration(seconds: 60),
    this.talkDuration = const Duration(minutes: 10),
    this.lastMinuteWarning = const Duration(minutes: 1),
    this.silenceHint = const Duration(seconds: 60),
    this.botReplyDelay = const Duration(milliseconds: 1800),
    this.matchCheckInterval = const Duration(seconds: 3),
    this.poolRefreshInterval = const Duration(seconds: 15),
  });

  /// 自動マッチングで待つ最大時間（Q9）
  final Duration waitTimeout;

  /// お試しトークの制限時間（Q13）
  final Duration talkDuration;

  /// 「あと1分」を表示するタイミング
  final Duration lastMinuteWarning;

  /// どちらも発言しないとき、💡お題ボタンを光らせるまでの時間（Q15）
  final Duration silenceHint;

  /// ボットが返事をするまでの時間
  final Duration botReplyDelay;

  /// 待機中に相手を探し直す間隔
  final Duration matchCheckInterval;

  /// 待機している人（ダミー）が入れ替わる間隔。null なら入れ替えない（テスト用）
  final Duration? poolRefreshInterval;

  static const _fast = bool.fromEnvironment('DEMO_FAST');

  factory TalkConfig.fromEnvironment() => _fast
      ? const TalkConfig(
          waitTimeout: Duration(seconds: 20),
          talkDuration: Duration(seconds: 90),
          lastMinuteWarning: Duration(seconds: 30),
          silenceHint: Duration(seconds: 10),
          poolRefreshInterval: Duration(seconds: 10),
        )
      : const TalkConfig();
}
