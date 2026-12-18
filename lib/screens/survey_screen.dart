import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../talk/bot_partner.dart';
import '../talk/talk_models.dart';
import '../talk/talk_providers.dart';
import '../widgets/common.dart';
import 'talk_result_screen.dart';

/// SCR: アンケート（お試しトーク終了後）
class SurveyScreen extends ConsumerStatefulWidget {
  const SurveyScreen({
    super.key,
    required this.partner,
    required this.bot,
    required this.myMessageCount,
    required this.endedBy,
  });

  final TalkPartner partner;
  final BotPartner bot;
  final int myMessageCount;
  final TalkEndReason endedBy;

  @override
  ConsumerState<SurveyScreen> createState() => _SurveyScreenState();
}

class _SurveyScreenState extends ConsumerState<SurveyScreen> {
  int _compatibility = 0;
  int _enjoyment = 0;
  bool? _wantAgain;
  final _comment = TextEditingController();

  bool get _complete => _compatibility > 0 && _enjoyment > 0 && _wantAgain != null;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _submit() {
    final record = TalkRecord(
      partner: widget.partner,
      myMessageCount: widget.myMessageCount,
      endedBy: widget.endedBy,
      survey: SurveyAnswer(
        compatibility: _compatibility,
        enjoyment: _enjoyment,
        wantAgain: _wantAgain!,
        comment: _comment.text.trim(),
      ),
      partnerWantsAgain: widget.bot.wantsToTalkAgain(
        rank: widget.partner.relation.rank,
        userMessageCount: widget.myMessageCount,
      ),
    );
    ref.read(talkHistoryProvider.notifier).add(record);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => TalkResultScreen(record: record)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.partner.user.nickname;
    final textTheme = Theme.of(context).textTheme;
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(title: const Text('アンケート'), automaticallyImplyLeading: false),
        body: PhoneFrame(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                widget.endedBy == TalkEndReason.timeUp
                    ? '時間になりました。$nameさんとのお試しトークはいかがでしたか？'
                    : '$nameさんとのお試しトークはいかがでしたか？',
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text('回答は相手には見えません。', style: textTheme.bodySmall),
              const SizedBox(height: 24),
              Text('1. 相性はどうでしたか？', style: textTheme.titleSmall),
              _Stars(key: const ValueKey('stars_compat'), value: _compatibility,
                  onChanged: (v) => setState(() => _compatibility = v)),
              const SizedBox(height: 16),
              Text('2. 会話は楽しかったですか？', style: textTheme.titleSmall),
              _Stars(key: const ValueKey('stars_enjoy'), value: _enjoyment,
                  onChanged: (v) => setState(() => _enjoyment = v)),
              const SizedBox(height: 16),
              Text('3. この人とまた話したいですか？', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('はい')),
                  ButtonSegment(value: false, label: Text('いいえ')),
                ],
                emptySelectionAllowed: true,
                selected: {?_wantAgain},
                onSelectionChanged: (s) => setState(() => _wantAgain = s.isEmpty ? null : s.first),
              ),
              const SizedBox(height: 4),
              Text('2人とも「はい」のときだけ、マッチ成立になります。', style: textTheme.bodySmall),
              const SizedBox(height: 16),
              Text('4. ひとこと感想（任意・相手には見せません）', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              TextField(
                controller: _comment,
                maxLength: 140,
                decoration: const InputDecoration(border: OutlineInputBorder()),
              ),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                onPressed: _complete ? _submit : null,
                child: const Text('回答する'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({super.key, required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            key: ValueKey('star_$i'),
            tooltip: '★$i',
            onPressed: () => onChanged(i),
            icon: Icon(i <= value ? Icons.star : Icons.star_border, color: color, size: 32),
          ),
      ],
    );
  }
}
