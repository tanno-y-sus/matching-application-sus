import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';

/// SCR: このアプリについて（出典・利用ルール）
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    Widget section(String title, List<String> lines) => Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                for (final l in lines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text('・$l', style: const TextStyle(height: 1.6)),
                  ),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('このアプリについて')),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            section('このアプリについて', [
              '学習目的・非営利のPoC（試作品）です。',
              '一覧に表示される人は、すべて架空のダミーユーザーです。',
              'お試しトークの相手（Step 1b）は、決まった返事をするボットです。',
            ]),
            section('出典', [
              '性格診断：OpenJung（openjung.org）の API を利用しています。設問データは CC BY-NC-SA 4.0 で提供されており、非営利の学習目的で利用しています。',
              '相性表：pairs.pink「16タイプ相性」の順位をもとに作成しました。',
              'MBTI は The Myers-Briggs Company の商標です。本アプリとは関係ありません。',
              '診断結果は自己理解のための参考情報であり、心理学的な診断ではありません。',
            ]),
            section('利用ルール', [
              '研修メンバーなど、限られた人だけで使います。',
              'ニックネームだけを使い、本名・連絡先・写真は入力しないでください。',
              '不快なことがあれば、お試しトークの退出・ブロックを使ってください。',
              '研修が終わったら、データは削除します。',
            ]),
          ],
        ),
      ),
    );
  }
}
