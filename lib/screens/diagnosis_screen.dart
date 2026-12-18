import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../api/openjung_client.dart';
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

  Future<void> _answer(List<Question> questions, int value) async {
    setState(() => _answers[questions[_index].id] = value);
    if (_index < questions.length - 1) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      if (mounted) setState(() => _index++);
    } else {
      await _submit(questions);
    }
  }

  Future<void> _submit(List<Question> questions) async {
    setState(() => _submitting = true);
    PersonalityResult result;
    try {
      result = await ref.read(openJungClientProvider).calculate(_answers);
    } on OpenJungException {
      // API に接続できないときは、アプリ内で同じ方式で採点する。
      result = scoreLocally(questions, _answers);
    }
    if (!mounted) return;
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
          data: (questions) => _submitting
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
