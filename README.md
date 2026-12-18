# matching_application（Soulmatch PoC）

性格から始まり、顔はあとから。
16タイプ性格診断と相性表で、相性の良い話し相手を見つける **学習目的・非営利の PoC** です。

## 現在の範囲（Step 1a）
ようこそ → ニックネーム入力 → 性格診断（32問）→ 診断結果 → ホーム → 相性の良い人（1〜5位）の一覧 → 相手の詳細

- 診断は [OpenJung API](https://openjung.org/api-docs) を利用（`save: false`）。接続できないときはアプリ内で同じ方式で採点
- 相性表は `assets/data/mbti_compatibility.json`（1位 → 5位の順に探す）
- 一覧のユーザーは `assets/data/dummy_users.json` の架空ユーザー64人
- 入力した内容はアプリを閉じると消えます（保存は Step 2 で対応）

## 動かし方
```bash
flutter pub get
flutter run -d chrome     # または -d windows
flutter test
```

## フォルダ構成
```text
lib/
├── main.dart
├── api/openjung_client.dart     # OpenJung API の呼び出し
├── scoring/local_scorer.dart    # API に接続できないときの予備の採点
├── matching/matcher.dart        # 1〜5位の順に相手を探すルール
├── models/                      # 設問・診断結果・相性表・ダミーユーザー
├── state/providers.dart         # Riverpod
├── theme/app_theme.dart         # 4グループの配色
├── widgets/common.dart          # 共通の部品
└── screens/                     # 各画面
```

## 出典
- 性格診断：OpenJung（openjung.org）。設問データは CC BY-NC-SA 4.0
- 相性表：pairs.pink「16タイプ相性」の順位をもとに作成
- MBTI は The Myers-Briggs Company の商標です。本アプリとは関係ありません
