import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/personality.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

/// SCR: 診断結果
class ResultScreen extends ConsumerWidget {
  const ResultScreen({super.key, this.isFirstTime = false});

  /// 診断直後なら true（「ホームへ」ボタンを出す）
  final bool isFirstTime;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(resultProvider);
    final tableAsync = ref.watch(compatibilityProvider);
    final textTheme = Theme.of(context).textTheme;

    if (result == null) {
      return const Scaffold(body: Center(child: Text('まだ診断していません')));
    }
    final color = TypeColors.of(result.type);

    return Scaffold(
      appBar: AppBar(
        title: const Text('診断結果'),
        automaticallyImplyLeading: !isFirstTime,
      ),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const SizedBox(height: 8),
            Center(child: Text('あなたのタイプは', style: textTheme.titleMedium)),
            const SizedBox(height: 12),
            Center(child: TypeBadge(result.type, large: true)),
            const SizedBox(height: 8),
            if (result.typeName != null)
              Center(
                child: Text(
                  '${result.typeName}（${result.typeNickname ?? ''}）',
                  style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            Center(
              child: Text(TypeColors.groupLabel(result.type),
                  style: textTheme.labelLarge?.copyWith(color: color)),
            ),
            if (result.isLocalFallback)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  '※ 診断サーバーに接続できなかったため、アプリ内で採点しました（タイプの判定方法は同じです）。',
                  style: textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (final d in Dimension.values)
                      DimensionBar(dimension: d, percentages: result.percentages, color: color),
                  ],
                ),
              ),
            ),
            if (result.description != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(result.description!, style: textTheme.bodyMedium?.copyWith(height: 1.7)),
                ),
              ),
            ],
            const SizedBox(height: 20),
            Text('相性の良いタイプ', style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            tableAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('相性表を読み込めませんでした: $e'),
              data: (table) => Column(
                children: [
                  for (final partner in table.fallbackOrder[result.type]!)
                    Builder(builder: (context) {
                      final rel = table.relationOf(result.type, partner);
                      return Card(
                        child: ListTile(
                          leading: TypeBadge(partner),
                          title: RelationBadge(rank: rel.rank, label: rel.label),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(rel.description),
                          ),
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '診断結果は自己理解のための参考情報です。心理学的な診断ではありません。',
              style: textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            if (isFirstTime)
              FilledButton(
                style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (route) => false,
                ),
                child: const Text('ホームへ'),
              ),
          ],
        ),
      ),
    );
  }
}
