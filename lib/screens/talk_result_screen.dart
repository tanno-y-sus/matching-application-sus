import 'package:material_ui/material_ui.dart';

import '../talk/talk_models.dart';
import '../widgets/common.dart';

/// SCR: お試しトークの結果
///
/// 2人とも「また話したい」ならマッチ成立（Q10）。
/// それ以外は「お疲れさまでした」とだけ表示し、相手の回答は伝えない。
class TalkResultScreen extends StatelessWidget {
  const TalkResultScreen({super.key, required this.record});

  final TalkRecord record;

  @override
  Widget build(BuildContext context) {
    final user = record.partner.user;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                UserAvatar(nickname: user.nickname, type: user.type, size: 88),
                const SizedBox(height: 16),
                if (record.matched) ...[
                  Text('マッチ成立！🎉', style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Text(
                    '${user.nickname}さんも「また話したい」を選びました。\n'
                    'ホームの「マッチした人」に表示されます。\n'
                    '（チャットの続きは Step 2 で使えるようになります）',
                    textAlign: TextAlign.center,
                    style: const TextStyle(height: 1.7),
                  ),
                ] else ...[
                  Text('お疲れさまでした', style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  const Text(
                    'お試しトークに参加してくれてありがとう。\nまた新しい出会いを探してみましょう。',
                    textAlign: TextAlign.center,
                    style: TextStyle(height: 1.7),
                  ),
                ],
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('ホームへ'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
