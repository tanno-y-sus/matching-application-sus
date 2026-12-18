import 'dart:math';

import '../models/compatibility.dart';
import '../models/dummy_user.dart';

/// 1つの順位（1位〜5位）に当てはまる相手のまとまり。
class MatchGroup {
  const MatchGroup({
    required this.relation,
    required this.partnerType,
    required this.users,
  });

  final Relation relation;
  final String partnerType;
  final List<DummyUser> users;
}

/// マッチングのルール（PoC仕様書 v0.4）。
///
/// - 相性表の 1位 → 2位 → … → 5位 の順に探す
/// - 6位以下とはマッチしない
/// - ブロックした相手は除外する
class PartnerMatcher {
  const PartnerMatcher(this.table);

  final CompatibilityTable table;

  /// 一覧画面用：1〜5位の順位ごとに、当てはまる人をまとめて返す（0人の順位も含む）。
  List<MatchGroup> groupsFor(
    String myType,
    List<DummyUser> users, {
    Set<String> blockedIds = const {},
  }) {
    final order = table.fallbackOrder[myType]!.take(table.maxRank);
    return [
      for (final partnerType in order)
        MatchGroup(
          relation: table.relationOf(myType, partnerType),
          partnerType: partnerType,
          users: users
              .where((u) => u.type == partnerType && !blockedIds.contains(u.id))
              .toList(),
        ),
    ];
  }

  /// 自動マッチング用（Step 1b で使う）：いちばん順位の高い人を1人選ぶ。
  /// 同じ順位に複数いる場合はランダム。見つからなければ null。
  DummyUser? pickPartner(
    String myType,
    List<DummyUser> waiting, {
    Set<String> blockedIds = const {},
    Random? random,
  }) {
    for (final group in groupsFor(myType, waiting, blockedIds: blockedIds)) {
      if (group.users.isNotEmpty) {
        final r = random ?? Random();
        return group.users[r.nextInt(group.users.length)];
      }
    }
    return null;
  }
}
