import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/openjung_client.dart';
import '../matching/matcher.dart';
import '../models/compatibility.dart';
import '../models/dummy_user.dart';
import '../models/personality.dart';

// ---- 外部 API ----

final openJungClientProvider = Provider<OpenJungClient>((ref) => OpenJungClient());

/// 診断の設問（日本語）。
final questionsProvider = FutureProvider<List<Question>>(
  (ref) => ref.watch(openJungClientProvider).fetchQuestions(locale: 'ja'),
);

// ---- 同梱データ ----

final compatibilityProvider = FutureProvider<CompatibilityTable>((ref) async {
  final raw = await rootBundle.loadString('assets/data/mbti_compatibility.json');
  return CompatibilityTable.fromJson(jsonDecode(raw) as Map<String, dynamic>);
});

final dummyUsersProvider = FutureProvider<List<DummyUser>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/dummy_users.json');
  return DummyUser.listFromJson(jsonDecode(raw) as Map<String, dynamic>);
});

final matcherProvider = FutureProvider<PartnerMatcher>(
  (ref) async => PartnerMatcher(await ref.watch(compatibilityProvider.future)),
);

// ---- 自分の情報（Step 1a ではアプリ起動中だけ保持） ----

class Profile {
  const Profile({required this.nickname, this.bio = ''});
  final String nickname;
  final String bio;
}

class ProfileNotifier extends Notifier<Profile?> {
  @override
  Profile? build() => null;

  void save(Profile profile) => state = profile;
}

final profileProvider = NotifierProvider<ProfileNotifier, Profile?>(ProfileNotifier.new);

class ResultNotifier extends Notifier<PersonalityResult?> {
  @override
  PersonalityResult? build() => null;

  void save(PersonalityResult result) => state = result;
}

final resultProvider =
    NotifierProvider<ResultNotifier, PersonalityResult?>(ResultNotifier.new);

/// ブロックしたユーザーの ID（Step 1b で使う。一覧からも除外する）。
class BlockedNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  void block(String id) => state = {...state, id};
}

final blockedProvider =
    NotifierProvider<BlockedNotifier, Set<String>>(BlockedNotifier.new);

/// 一覧画面用：自分のタイプから見た 1〜5位 の相手。
final matchGroupsProvider = FutureProvider<List<MatchGroup>>((ref) async {
  final result = ref.watch(resultProvider);
  if (result == null) return const [];
  final matcher = await ref.watch(matcherProvider.future);
  final users = await ref.watch(dummyUsersProvider.future);
  return matcher.groupsFor(
    result.type,
    users,
    blockedIds: ref.watch(blockedProvider),
  );
});
