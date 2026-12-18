import '../models/compatibility.dart';
import '../models/dummy_user.dart';

/// お試しトークの1メッセージ。
class TalkMessage {
  const TalkMessage({
    required this.fromMe,
    required this.text,
    required this.at,
    this.system = false,
  });

  final bool fromMe;
  final String text;
  final DateTime at;

  /// アプリからのお知らせ（「あと1分です」など）
  final bool system;
}

/// 自動マッチングで決まった相手。
class TalkPartner {
  const TalkPartner({required this.user, required this.relation});

  final DummyUser user;
  final Relation relation;
}

/// トーク後のアンケート（Q10: 2人とも「また話したい」でマッチ成立）。
class SurveyAnswer {
  const SurveyAnswer({
    required this.compatibility,
    required this.enjoyment,
    required this.wantAgain,
    this.comment = '',
  });

  /// 相性はどうでしたか？（★1〜5）
  final int compatibility;

  /// 会話は楽しかったですか？（★1〜5）
  final int enjoyment;

  /// この人とまた話したいですか？
  final bool wantAgain;

  /// ひとこと感想（相手には見せない）
  final String comment;
}

/// 1回のお試しトークの記録（相性表の答え合わせに使う）。
class TalkRecord {
  const TalkRecord({
    required this.partner,
    required this.myMessageCount,
    required this.endedBy,
    required this.survey,
    required this.partnerWantsAgain,
  });

  final TalkPartner partner;
  final int myMessageCount;
  final TalkEndReason endedBy;
  final SurveyAnswer survey;

  /// 相手（ボット）の回答。画面には出さない（Q10）。
  final bool partnerWantsAgain;

  bool get matched => survey.wantAgain && partnerWantsAgain;
}

enum TalkEndReason { timeUp, left }
