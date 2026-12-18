import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/personality.dart';

/// OpenJung API（https://openjung.org/api-docs）の呼び出しをまとめたクラス。
/// 認証は不要。研究用の記録には送らない（save: false）。
class OpenJungClient {
  OpenJungClient({http.Client? client, this.baseUrl = 'https://openjung.org/api'})
      : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;

  static const _timeout = Duration(seconds: 15);

  Future<List<Question>> fetchQuestions({String locale = 'ja'}) async {
    final res = await _send(
      () => _client.get(Uri.parse('$baseUrl/questions?locale=$locale')),
    );
    return _parse(res, (json) {
      final list = (json['questions'] as List)
          .map((q) => Question.fromJson(q as Map<String, dynamic>))
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id));
      if (list.isEmpty) throw const FormatException('設問が0件です');
      return list;
    });
  }

  /// [answers] は 設問ID → 1〜5 の回答。
  Future<PersonalityResult> calculate(
    Map<int, int> answers, {
    String locale = 'ja',
  }) async {
    final body = jsonEncode({
      'answers': {for (final e in answers.entries) '${e.key}': e.value},
      'locale': locale,
      'save': false,
    });
    final res = await _send(
      () => _client.post(
        Uri.parse('$baseUrl/calculate'),
        headers: {'Content-Type': 'application/json'},
        body: body,
      ),
    );
    return _parse(res, PersonalityResult.fromApiJson);
  }

  /// 応答の JSON を読み取る。HTML（キャッシュやプロキシのページ）や、
  /// 形の違う JSON が返ってきた場合も OpenJungException にそろえる。
  T _parse<T>(http.Response res, T Function(Map<String, dynamic> json) read) {
    try {
      final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      if (json['error'] != null) {
        throw OpenJungException('APIエラー ${json['code'] ?? ''} ${json['error']}');
      }
      return read(json);
    } on OpenJungException {
      rethrow;
    } catch (e) {
      throw OpenJungException('想定外の応答が返ってきました（$e）');
    }
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    final http.Response res;
    try {
      res = await request().timeout(_timeout);
    } catch (e) {
      throw OpenJungException('通信に失敗しました（$e）');
    }
    if (res.statusCode != 200) {
      String detail = '';
      try {
        final err = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        detail = ' ${err['code'] ?? ''} ${err['error'] ?? ''}';
      } catch (_) {}
      throw OpenJungException('APIエラー（HTTP ${res.statusCode}）$detail');
    }
    return res;
  }
}

class OpenJungException implements Exception {
  OpenJungException(this.message);
  final String message;
  @override
  String toString() => message;
}
