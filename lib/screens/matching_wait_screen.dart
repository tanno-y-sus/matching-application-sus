import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import '../talk/talk_models.dart';
import '../talk/talk_providers.dart';
import '../widgets/common.dart';
import 'trial_talk_screen.dart';

/// SCR: 自動マッチング待機
///
/// 待機している人の中から、相性表の 1位 → 5位 の順に相手を探す。
/// 最大60秒（Q9）待って見つからなければ「今は相手がいません」。
class MatchingWaitScreen extends ConsumerStatefulWidget {
  const MatchingWaitScreen({super.key});

  @override
  ConsumerState<MatchingWaitScreen> createState() => _MatchingWaitScreenState();
}

class _MatchingWaitScreenState extends ConsumerState<MatchingWaitScreen> {
  Timer? _tick;
  Timer? _check;
  int _elapsedSec = 0;
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    final config = ref.read(talkConfigProvider);
    setState(() {
      _elapsedSec = 0;
      _timedOut = false;
    });
    _tick?.cancel();
    _check?.cancel();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _elapsedSec++);
      if (Duration(seconds: _elapsedSec) >= config.waitTimeout) _giveUp();
    });
    _check = Timer.periodic(config.matchCheckInterval, (_) => _tryMatch());
  }

  /// 待っている人の中から相手を探す。
  /// 相性表は build() で読み込みを始めているので、ここでは読み込み済みの値だけを使う
  /// （await しないので、画面を閉じた後に ref を触ることがない）。
  void _tryMatch() {
    if (!mounted || _timedOut) return;
    final result = ref.read(resultProvider);
    final matcher = ref.read(matcherProvider).value;
    final table = ref.read(compatibilityProvider).value;
    if (result == null || matcher == null || table == null) return;
    final partner = matcher.pickPartner(
      result.type,
      ref.read(waitingPoolProvider),
      blockedIds: ref.read(blockedProvider),
      random: ref.read(randomProvider),
    );
    if (partner == null) return;
    _stopTimers();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => TrialTalkScreen(
          partner: TalkPartner(user: partner, relation: table.relationOf(result.type, partner.type)),
        ),
      ),
    );
  }

  void _giveUp() {
    _stopTimers();
    if (mounted) setState(() => _timedOut = true);
  }

  void _stopTimers() {
    _tick?.cancel();
    _check?.cancel();
  }

  @override
  void dispose() {
    _stopTimers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(talkConfigProvider);
    final waiting = ref.watch(waitingPoolProvider).length;
    ref.watch(matcherProvider); // 相性表の読み込みを始めておく（_tryMatch で使う）
    final textTheme = Theme.of(context).textTheme;
    final remaining = config.waitTimeout.inSeconds - _elapsedSec;

    return Scaffold(
      appBar: AppBar(title: const Text('自動マッチング')),
      body: PhoneFrame(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              if (!_timedOut) ...[
                const SizedBox(
                  width: 96,
                  height: 96,
                  child: CircularProgressIndicator(strokeWidth: 6),
                ),
                const SizedBox(height: 32),
                Text('相性の良い人を探しています…', style: textTheme.titleMedium),
                const SizedBox(height: 8),
                Text('1位の人を優先し、いなければ5位までの順に探します', style: textTheme.bodySmall),
                const SizedBox(height: 24),
                Text('いま待っている人：$waiting 人', style: textTheme.bodyLarge),
                const SizedBox(height: 4),
                Text('あと $remaining 秒', style: textTheme.bodySmall),
              ] else ...[
                const Text('🌙', style: TextStyle(fontSize: 56)),
                const SizedBox(height: 16),
                Text('今は相手がいません', style: textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  '少し時間をおいて、もう一度試してみてください。\n（いま待っている人：$waiting 人）',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: _start, child: const Text('もう一度探す')),
              ],
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(_timedOut ? 'ホームに戻る' : 'キャンセル'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
