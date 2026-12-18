/// 性格診断まわりのモデル。
library;

/// 4つの次元。左側（低スコア側）と右側（高スコア側）の文字を持つ。
/// OpenJung の採点では、スコア 8〜40 のうち 24 以下が左側の文字になる。
enum Dimension {
  ei('EI', 'E', 'I', '外向', '内向'),
  sn('SN', 'S', 'N', '感覚', '直観'),
  tf('TF', 'F', 'T', '感情', '思考'),
  jp('JP', 'J', 'P', '判断', '知覚');

  const Dimension(this.code, this.low, this.high, this.lowLabel, this.highLabel);

  final String code;
  final String low;
  final String high;
  final String lowLabel;
  final String highLabel;

  static Dimension fromCode(String code) =>
      Dimension.values.firstWhere((d) => d.code == code);
}

/// 診断の設問（OpenJung GET /api/questions の1件）。
class Question {
  const Question({
    required this.id,
    required this.dimension,
    required this.leftTrait,
    required this.rightTrait,
  });

  final int id;
  final Dimension dimension;
  final String leftTrait;
  final String rightTrait;

  factory Question.fromJson(Map<String, dynamic> json) => Question(
        id: json['id'] as int,
        dimension: Dimension.fromCode(json['dimension'] as String),
        leftTrait: json['leftTrait'] as String,
        rightTrait: json['rightTrait'] as String,
      );
}

/// 診断結果。
class PersonalityResult {
  const PersonalityResult({
    required this.type,
    required this.scores,
    required this.percentages,
    this.typeName,
    this.typeNickname,
    this.description,
    this.isLocalFallback = false,
  });

  /// 例: "ENFP"
  final String type;

  /// 各次元のスコア（8〜40）。キーは "EI" "SN" "TF" "JP"。
  final Map<String, int> scores;

  /// 各文字の割合（0〜100）。キーは "E" "I" "S" "N" "T" "F" "J" "P"。
  final Map<String, int> percentages;

  final String? typeName;
  final String? typeNickname;
  final String? description;

  /// API に接続できず、アプリ内で採点した場合 true。
  final bool isLocalFallback;

  factory PersonalityResult.fromApiJson(Map<String, dynamic> json) {
    final result = (json['result'] ?? json) as Map<String, dynamic>;
    final info = result['typeInfo'] as Map<String, dynamic>?;
    return PersonalityResult(
      type: result['type'] as String,
      scores: _intMap(result['scores']),
      percentages: _intMap(result['percentages']),
      typeName: info?['name'] as String?,
      typeNickname: info?['nickname'] as String?,
      description: info?['description'] as String?,
    );
  }

  static Map<String, int> _intMap(Object? value) => {
        for (final e in (value as Map<String, dynamic>).entries)
          e.key: (e.value as num).round(),
      };
}
