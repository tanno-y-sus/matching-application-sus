/// 相性表（assets/data/mbti_compatibility.json）のモデル。
library;

/// 関係の種類（1位=双対 … 16位=衝突）。
class Relation {
  const Relation({
    required this.rank,
    required this.key,
    required this.label,
    required this.description,
    required this.weight,
  });

  final int rank;
  final String key;
  final String label;
  final String description;
  final double weight;

  factory Relation.fromJson(Map<String, dynamic> json) => Relation(
        rank: json['rank'] as int,
        key: json['key'] as String,
        label: json['label'] as String,
        description: json['description'] as String,
        weight: (json['weight'] as num).toDouble(),
      );
}

class CompatibilityTable {
  CompatibilityTable({
    required this.types,
    required this.relationsByRank,
    required this.rankMatrix,
    required this.fallbackOrder,
    required this.maxRank,
  });

  final List<String> types;
  final Map<int, Relation> relationsByRank;

  /// rankMatrix[自分][相手] = 順位（1〜16）
  final Map<String, Map<String, int>> rankMatrix;

  /// fallbackOrder[自分] = 1位〜5位の相手タイプ
  final Map<String, List<String>> fallbackOrder;

  /// 何位まで探すか（PoC では 5）
  final int maxRank;

  factory CompatibilityTable.fromJson(Map<String, dynamic> json) {
    final relations = {
      for (final r in (json['relations'] as List))
        (r as Map<String, dynamic>)['rank'] as int: Relation.fromJson(r),
    };
    final matrix = <String, Map<String, int>>{};
    (json['matrix'] as Map<String, dynamic>).forEach((a, row) {
      matrix[a] = {
        for (final e in (row as Map<String, dynamic>).entries)
          e.key: (e.value as Map<String, dynamic>)['rank'] as int,
      };
    });
    return CompatibilityTable(
      types: List<String>.from(json['types'] as List),
      relationsByRank: relations,
      rankMatrix: matrix,
      fallbackOrder: {
        for (final e in (json['fallbackOrder'] as Map<String, dynamic>).entries)
          e.key: List<String>.from(e.value as List),
      },
      maxRank: (json['matchingMode'] as Map<String, dynamic>)['maxRank'] as int,
    );
  }

  int rankOf(String me, String other) => rankMatrix[me]![other]!;

  Relation relationOf(String me, String other) =>
      relationsByRank[rankOf(me, other)]!;
}
