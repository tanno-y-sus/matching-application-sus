import '../models/personality.dart';

/// OpenJung API に接続できないときの予備の採点（OEJTS の合計点方式）。
///
/// - 各次元 8問の回答（1〜5）を合計して 8〜40 点
/// - 24 点以下は左側の文字（E / S / F / J）、25 点以上は右側の文字（I / N / T / P）
/// - 右側の割合 = (点数 - 8) / 32
///
/// API の実際の結果（2026-12-18 に確認）と同じ計算になる。
PersonalityResult scoreLocally(List<Question> questions, Map<int, int> answers) {
  final scores = <String, int>{for (final d in Dimension.values) d.code: 0};
  for (final q in questions) {
    final a = answers[q.id];
    if (a == null) {
      throw ArgumentError('設問 ${q.id} が未回答です');
    }
    scores[q.dimension.code] = scores[q.dimension.code]! + a;
  }

  final type = StringBuffer();
  final percentages = <String, int>{};
  for (final d in Dimension.values) {
    final score = scores[d.code]!;
    type.write(score <= 24 ? d.low : d.high);
    final high = ((score - 8) / 32 * 100).round();
    percentages[d.high] = high;
    percentages[d.low] = 100 - high;
  }

  return PersonalityResult(
    type: type.toString(),
    scores: scores,
    percentages: percentages,
    isLocalFallback: true,
  );
}
