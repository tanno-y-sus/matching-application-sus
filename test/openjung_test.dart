import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:matching_application/api/openjung_client.dart';
import 'package:matching_application/models/personality.dart';
import 'package:matching_application/scoring/local_scorer.dart';

/// OpenJung の設問の並び（JP, TF, EI, SN の繰り返し）を再現した32問。
List<Question> fakeQuestions() {
  const dims = [Dimension.jp, Dimension.tf, Dimension.ei, Dimension.sn];
  return [
    for (var id = 1; id <= 32; id++)
      Question(id: id, dimension: dims[(id - 1) % 4], leftTrait: 'L$id', rightTrait: 'R$id'),
  ];
}

void main() {
  group('予備の採点（scoreLocally）', () {
    test('API で確認した結果と同じになる', () {
      // 2026-12-18 に API へ送った回答：EIは1、SNは5、それ以外は3
      // → API の結果: ENFJ, EI=8, SN=40, TF=24, JP=24, E100 N100 F50 J50
      final answers = {
        for (var id = 1; id <= 32; id++) id: id % 4 == 3 ? 1 : (id % 4 == 0 ? 5 : 3),
      };
      final r = scoreLocally(fakeQuestions(), answers);
      expect(r.type, 'ENFJ');
      expect(r.scores, {'EI': 8, 'SN': 40, 'TF': 24, 'JP': 24});
      expect(r.percentages['E'], 100);
      expect(r.percentages['N'], 100);
      expect(r.percentages['F'], 50);
      expect(r.percentages['J'], 50);
      expect(r.isLocalFallback, isTrue);
    });

    test('すべて5なら INTP', () {
      final r = scoreLocally(fakeQuestions(), {for (var id = 1; id <= 32; id++) id: 5});
      expect(r.type, 'INTP');
      expect(r.percentages['I'], 100);
    });

    test('未回答があればエラー', () {
      expect(() => scoreLocally(fakeQuestions(), {1: 3}), throwsArgumentError);
    });
  });

  group('OpenJungClient', () {
    test('設問を取得して ID 順に並べる', () async {
      final client = OpenJungClient(
        client: MockClient((req) async {
          expect(req.url.toString(), 'https://openjung.org/api/questions?locale=ja');
          return http.Response.bytes(
            utf8.encode(jsonEncode({
              'totalQuestions': 2,
              'questions': [
                {'id': 2, 'dimension': 'TF', 'leftTrait': 'まず信じたい', 'rightTrait': 'まず疑ってみる'},
                {'id': 1, 'dimension': 'JP', 'leftTrait': 'リストを作る', 'rightTrait': '記憶に頼る'},
              ],
            })),
            200,
          );
        }),
      );
      final qs = await client.fetchQuestions();
      expect(qs.map((q) => q.id), [1, 2]);
      expect(qs.first.dimension, Dimension.jp);
      expect(qs.first.leftTrait, 'リストを作る');
    });

    test('採点は save:false で送り、結果を読み取る', () async {
      final client = OpenJungClient(
        client: MockClient((req) async {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['save'], isFalse);
          expect(body['locale'], 'ja');
          expect((body['answers'] as Map).length, 32);
          return http.Response.bytes(
            utf8.encode(jsonEncode({
              'result': {
                'type': 'ENFJ',
                'scores': {'EI': 8, 'SN': 40, 'TF': 24, 'JP': 24},
                'percentages': {'E': 100, 'I': 0, 'S': 0, 'N': 100, 'F': 50, 'T': 50, 'J': 50, 'P': 50},
                'typeInfo': {'name': '主人公', 'nickname': '与える人', 'description': '説明'},
                'shareUrl': 'https://example.invalid',
              },
            })),
            200,
          );
        }),
      );
      final r = await client.calculate({for (var id = 1; id <= 32; id++) id: 3});
      expect(r.type, 'ENFJ');
      expect(r.typeName, '主人公');
      expect(r.percentages['N'], 100);
      expect(r.isLocalFallback, isFalse);
    });

    test('HTML（キャッシュやプロキシのページ）が返ってきても OpenJungException', () async {
      final client = OpenJungClient(
        client: MockClient((_) async => http.Response('<!DOCTYPE html><html></html>', 200)),
      );
      expect(() => client.calculate({1: 3}), throwsA(isA<OpenJungException>()));
      expect(() => client.fetchQuestions(), throwsA(isA<OpenJungException>()));
    });

    test('形の違う JSON や error 付きの 200 応答でも OpenJungException', () async {
      for (final body in [
        {'result': {'type': null}},
        {'error': 'rate limited', 'code': 'RATE_LIMIT'},
        {'questions': []},
      ]) {
        final client = OpenJungClient(
          client: MockClient((_) async => http.Response(jsonEncode(body), 200)),
        );
        await expectLater(client.calculate({1: 3}), throwsA(isA<OpenJungException>()));
        await expectLater(client.fetchQuestions(), throwsA(isA<OpenJungException>()));
      }
    });

    test('エラー時は OpenJungException', () async {
      final client = OpenJungClient(
        client: MockClient((_) async => http.Response(
              jsonEncode({'error': 'Not all questions answered', 'code': 'INCOMPLETE_ANSWERS'}),
              400,
            )),
      );
      expect(() => client.calculate({1: 3}), throwsA(isA<OpenJungException>()));
    });
  });
}
