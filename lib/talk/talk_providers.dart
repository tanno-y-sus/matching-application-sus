import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dummy_user.dart';
import '../state/providers.dart';
import 'talk_config.dart';
import 'talk_models.dart';

final talkConfigProvider = Provider<TalkConfig>((ref) => TalkConfig.fromEnvironment());

final randomProvider = Provider<Random>((ref) => Random());

/// お題カード：関係の key（dual など）→ お題のリスト
final topicsProvider = FutureProvider<Map<String, List<String>>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/topics.json');
  final json = jsonDecode(raw) as Map<String, dynamic>;
  return {
    for (final e in (json['topics'] as Map<String, dynamic>).entries)
      e.key: List<String>.from(e.value as List),
  };
});

/// いま自動マッチングを待っている人（Step 1b ではダミーユーザーの一部をランダムに選ぶ）。
/// Step 2 で Firestore の待機コレクションに置き換える。
class WaitingPoolNotifier extends Notifier<List<DummyUser>> {
  Timer? _timer;

  @override
  List<DummyUser> build() {
    final usersAsync = ref.watch(dummyUsersProvider);
    final interval = ref.watch(talkConfigProvider).poolRefreshInterval;
    _timer?.cancel();
    if (interval != null) {
      _timer = Timer.periodic(interval, (_) => _reshuffle());
    }
    ref.onDispose(() => _timer?.cancel());
    final users = usersAsync.value;
    return users == null ? const [] : _pick(users);
  }

  /// 各ユーザーが 15% の確率でオンライン（約10人）。
  List<DummyUser> _pick(List<DummyUser> users) {
    final r = ref.read(randomProvider);
    return users.where((_) => r.nextDouble() < 0.15).toList();
  }

  void _reshuffle() {
    final users = ref.read(dummyUsersProvider).value;
    if (users != null) state = _pick(users);
  }
}

final waitingPoolProvider =
    NotifierProvider<WaitingPoolNotifier, List<DummyUser>>(WaitingPoolNotifier.new);

/// これまでのお試しトークの記録。
class TalkHistoryNotifier extends Notifier<List<TalkRecord>> {
  @override
  List<TalkRecord> build() => const [];

  void add(TalkRecord record) => state = [...state, record];
}

final talkHistoryProvider =
    NotifierProvider<TalkHistoryNotifier, List<TalkRecord>>(TalkHistoryNotifier.new);

/// マッチ成立した相手（ブロックした人は除く）。
final matchedUsersProvider = Provider<List<TalkPartner>>((ref) {
  final blocked = ref.watch(blockedProvider);
  final seen = <String>{};
  return [
    for (final r in ref.watch(talkHistoryProvider).reversed)
      if (r.matched && !blocked.contains(r.partner.user.id) && seen.add(r.partner.user.id))
        r.partner,
  ];
});
