import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:matching_application/matching/matcher.dart';
import 'package:matching_application/models/compatibility.dart';
import 'package:matching_application/models/dummy_user.dart';

void main() {
  late CompatibilityTable table;
  late List<DummyUser> users;
  late PartnerMatcher matcher;

  setUpAll(() {
    table = CompatibilityTable.fromJson(
      jsonDecode(File('assets/data/mbti_compatibility.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    users = DummyUser.listFromJson(
      jsonDecode(File('assets/data/dummy_users.json').readAsStringSync())
          as Map<String, dynamic>,
    );
    matcher = PartnerMatcher(table);
  });

  DummyUser user(String id, String type) =>
      DummyUser(id: id, nickname: id, type: type, bio: '', percentages: const {});

  group('相性表', () {
    test('16タイプすべてに 1〜5位 の相手がいる', () {
      expect(table.types, hasLength(16));
      for (final t in table.types) {
        expect(table.fallbackOrder[t], hasLength(5));
      }
      expect(table.maxRank, 5);
    });

    test('1位（双対）はお互いに1位', () {
      for (final t in table.types) {
        final best = table.fallbackOrder[t]!.first;
        expect(table.fallbackOrder[best]!.first, t);
        expect(table.relationOf(t, best).label, '双対関係');
      }
    });

    test('1〜5位の関係は、相手から見ても同じ順位', () {
      for (final t in table.types) {
        for (final p in table.fallbackOrder[t]!) {
          expect(table.rankOf(p, t), table.rankOf(t, p), reason: '$t ⇔ $p');
        }
      }
    });
  });

  group('一覧（groupsFor）', () {
    test('INTJ は ESFJ, ISFP, ENTP, INFJ, ENFJ の順', () {
      final groups = matcher.groupsFor('INTJ', users);
      expect(groups.map((g) => g.partnerType),
          ['ESFJ', 'ISFP', 'ENTP', 'INFJ', 'ENFJ']);
      expect(groups.map((g) => g.relation.rank), [1, 2, 3, 4, 5]);
    });

    test('ダミーデータでは、どのタイプにも各順位4人ずついる', () {
      for (final t in table.types) {
        for (final g in matcher.groupsFor(t, users)) {
          expect(g.users, hasLength(4));
          expect(g.users.every((u) => u.type == g.partnerType), isTrue);
        }
      }
    });

    test('ブロックした人は一覧から外れる', () {
      final esfj = users.firstWhere((u) => u.type == 'ESFJ');
      final groups = matcher.groupsFor('INTJ', users, blockedIds: {esfj.id});
      expect(groups.first.users.map((u) => u.id), isNot(contains(esfj.id)));
      expect(groups.first.users, hasLength(3));
    });
  });

  group('自動マッチング（pickPartner）', () {
    test('1位がいれば1位の人を選ぶ', () {
      final waiting = [user('a', 'ENFJ'), user('b', 'ESFJ'), user('c', 'ISFP')];
      expect(matcher.pickPartner('INTJ', waiting)!.id, 'b');
    });

    test('1位がいなければ、次に順位の高い人を選ぶ', () {
      final waiting = [user('a', 'ENFJ'), user('c', 'ENTP')];
      expect(matcher.pickPartner('INTJ', waiting)!.id, 'c'); // 3位 > 5位
    });

    test('6位以下しかいなければマッチしない', () {
      // INTJ の 6位は ESTJ、16位は ESFP
      final waiting = [user('a', 'ESTJ'), user('b', 'ESFP'), user('c', 'INTJ')];
      expect(matcher.pickPartner('INTJ', waiting), isNull);
    });

    test('同じ順位に複数いればランダム', () {
      final waiting = [user('a', 'ESFJ'), user('b', 'ESFJ')];
      final picked = {
        for (var seed = 0; seed < 20; seed++)
          matcher.pickPartner('INTJ', waiting, random: Random(seed))!.id,
      };
      expect(picked, {'a', 'b'});
    });

    test('ブロックした人は選ばない', () {
      final waiting = [user('a', 'ESFJ'), user('b', 'ISFP')];
      expect(matcher.pickPartner('INTJ', waiting, blockedIds: {'a'})!.id, 'b');
    });
  });
}
