import 'dart:math';

import '../models/dummy_user.dart';

/// Step 1b 用：ダミーユーザーを「決まった返事をするボット」にする。
class BotPartner {
  BotPartner(this.user, {Random? random}) : _random = random ?? Random();

  final DummyUser user;
  final Random _random;
  int _next = 0;

  static const _fallbackReplies = [
    'そうなんですね！',
    'もっと聞かせてください。',
    'いいですね😊',
  ];

  String greeting() => 'はじめまして、${user.nickname}です。よろしくお願いします！';

  /// ユーザーの発言への返事（定型文を順番に返す）。
  String replyTo(String message) {
    final replies = user.botReplies.isEmpty ? _fallbackReplies : user.botReplies;
    if (message.startsWith(topicPrefix)) {
      return 'お、いいお題ですね！ うーん…${replies[_next++ % replies.length]}';
    }
    return replies[_next++ % replies.length];
  }

  /// アンケートで「また話したい」を選ぶか。
  /// 相性の順位が高いほど、またユーザーがたくさん話したほど選びやすい。
  bool wantsToTalkAgain({required int rank, required int userMessageCount}) {
    if (userMessageCount == 0) return false;
    final base = const {1: 0.8, 2: 0.7, 3: 0.6, 4: 0.5, 5: 0.5}[rank] ?? 0.3;
    final bonus = min(userMessageCount, 5) * 0.03;
    return _random.nextDouble() < base + bonus;
  }

  static const topicPrefix = '💡お題：';
}
