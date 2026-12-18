import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/personality.dart';
import '../scoring/local_scorer.dart';
import '../state/providers.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

/// SCR: 診断（32問）
///
/// 1画面に1問。左右の特徴のどちらに近いかを5段階で答える。
/// 1 = 左に強く当てはまる … 5 = 右に強く当てはまる（OpenJung の仕様）。
class DiagnosisScreen extends ConsumerStatefulWidget {
  const DiagnosisScreen({super.key});

  @override
  ConsumerState<DiagnosisScreen> createState() => _DiagnosisScreenState();
}

class _DiagnosisScreenState extends ConsumerState<DiagnosisScreen> {
  final Map<int, int> _answers = {};
  int _index = 0;
  bool _submitting = false;

  /// 次の質問へ切り替わるまでの短い間（連打で質問が飛ばされるのを防ぐ）
  bool _advancing = false;

  int? _firstUnanswered(List<Question> questions) {
    for (var i = 0; i < questions.length; i++) {
      if (!_answers.containsKey(questions[i].id)) return i;
    }
    return null;
  }

  Future<void> _answer(List<Question> questions, int value) async {
    // 不具合の修正（2026-12-18）：切り替え中の連打を無視する。
    // 以前は連打すると質問番号が2つ以上進み、未回答の質問が残ったり、
    // 番号が範囲外になってエラー画面が出たりしていた。
    if (_advancing || _submitting) return;
    final current = _index;
    setState(() => _answers[questions[current].id] = value);

    // 次に進む質問：最後の質問でなければ次の質問、最後なら未回答の質問（なければ採点へ）
    final next = current < questions.length - 1 ? current + 1 : _firstUnanswered(questions);
    if (next == null) {
      await _submit(questions);
      return;
    }
    _advancing = true;
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    setState(() {
      _index = next;
      _advancing = false;
    });
  }

  /// 採点に失敗したときのメッセージ（null なら失敗していない）
  String? _submitError;

  Future<void> _submit(List<Question> questions) async {
    if (_submitting) return; // 最後の回答の二度押し対策
    // 未回答の質問があれば、採点せずにその質問へ戻る
    final missing = _firstUnanswered(questions);
    if (missing != null) {
      setState(() {
        _index = missing;
        _submitError = null;
      });
      return;
    }
    setState(() {
      _submitting = true;
      _submitError = null;
    });

    PersonalityResult? result;
    try {
      result = await ref.read(openJungClientProvider).calculate(_answers);
    } catch (e) {
      // API に接続できない・想定外の応答が返ってきたときは、アプリ内で同じ方式で採点する。
      // （どんな種類のエラーでも、読み込み中のまま止まらないようにする）
      debugPrint('OpenJung の採点に失敗したため、アプリ内で採点します: $e');
      try {
        result = scoreLocally(questions, _answers);
      } catch (e2) {
        debugPrint('アプリ内の採点にも失敗しました: $e2');
      }
    }
    if (!mounted) return;
    if (result == null) {
      setState(() {
        _submitting = false;
        _submitError = '診断結果を計算できませんでした。\nもう一度お試しください。';
      });
      return;
    }
    ref.read(resultProvider.notifier).save(result);
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const ResultScreen(isFirstTime: true)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final questionsAsync = ref.watch(questionsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('性格診断')),
      body: PhoneFrame(
        child: questionsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(
            message: '設問を読み込めませんでした。\nインターネット接続を確認してください。\n\n$e',
            onRetry: () => ref.invalidate(questionsProvider),
          ),
          data: (questions) => _submitError != null
              ? ErrorView(message: _submitError!, onRetry: () => _submit(questions))
              : _submitting
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('あなたのタイプを診断しています…'),
                    ],
                  ),
                )
              : _buildQuestion(context, questions),
        ),
      ),
    );
  }

  Widget _buildQuestion(BuildContext context, List<Question> questions) {
    final q = questions[_index];
    final selected = _answers[q.id];
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${_index + 1} / ${questions.length}', style: textTheme.labelLarge),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (_index + 1) / questions.length,
              minHeight: 8,
            ),
          ),
          const SizedBox(height: 32),
          Text('あなたはどちらに近いですか？',
              textAlign: TextAlign.center, style: textTheme.titleMedium),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _TraitCard(text: q.leftTrait, color: scheme.primary)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('or'),
              ),
              Expanded(child: _TraitCard(text: q.rightTrait, color: scheme.tertiary)),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var v = 1; v <= 5; v++)
                _ScaleButton(
                  key: ValueKey('answer_$v'),
                  size: const [44.0, 36.0, 28.0, 36.0, 44.0][v - 1],
                  color: v < 3 ? scheme.primary : (v > 3 ? scheme.tertiary : scheme.outline),
                  selected: selected == v,
                  onTap: () => _answer(questions, v),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('← 左に近い', style: textTheme.labelSmall),
              const Spacer(),
              Text('どちらでもない', style: textTheme.labelSmall),
              const Spacer(),
              Text('右に近い →', style: textTheme.labelSmall),
            ],
          ),
          const Spacer(),
          if (_index > 0)
            TextButton.icon(
              onPressed: () => setState(() => _index--),
              icon: const Icon(Icons.arrow_back),
              label: const Text('前の質問に戻る'),
            ),
        ],
      ),
    );
  }
}

class _TraitCard extends StatelessWidget {
  const _TraitCard({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 96),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w600, height: 1.5),
      ),
    );
  }
}

class _ScaleButton extends StatelessWidget {
  const _ScaleButton({
    super.key,
    required this.size,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final double size;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected ? color : Colors.transparent,
          border: Border.all(color: color, width: 2.5),
        ),
      ),
    );
  }
}
