/// PoC 用の架空ユーザー（assets/data/dummy_users.json）。
class DummyUser {
  const DummyUser({
    required this.id,
    required this.nickname,
    required this.type,
    required this.bio,
    required this.percentages,
  });

  final String id;
  final String nickname;
  final String type;
  final String bio;
  final Map<String, int> percentages;

  factory DummyUser.fromJson(Map<String, dynamic> json) => DummyUser(
        id: json['id'] as String,
        nickname: json['nickname'] as String,
        type: json['type'] as String,
        bio: json['bio'] as String,
        percentages: {
          for (final e in (json['percentages'] as Map<String, dynamic>).entries)
            e.key: (e.value as num).round(),
        },
      );

  static List<DummyUser> listFromJson(Map<String, dynamic> json) =>
      (json['users'] as List)
          .map((u) => DummyUser.fromJson(u as Map<String, dynamic>))
          .toList();
}
