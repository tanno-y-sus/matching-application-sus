import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'diagnosis_screen.dart';
import 'match_list_screen.dart';
import 'result_screen.dart';

/// SCR: ホーム
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final result = ref.watch(resultProvider);
    final textTheme = Theme.of(context).textTheme;
    final nickname = profile?.nickname ?? 'ゲスト';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Soulmatch'),
        actions: [
          IconButton(
            tooltip: 'このアプリについて',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
        ],
      ),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // 自分の性格カード
            if (result != null)
              Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ResultScreen()),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        UserAvatar(nickname: nickname, type: result.type, size: 56),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(nickname,
                                  style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  TypeBadge(result.type),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      result.typeName ?? TypeColors.groupLabel(result.type),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 24),

            // 自動マッチング（Step 1b で実装）
            FilledButton.icon(
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(20)),
              onPressed: null,
              icon: const Icon(Icons.bolt),
              label: const Text('自動マッチング（Step 1b で実装予定）'),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text('いま待っている人：— 人（Step 1b で表示）', style: textTheme.bodySmall),
            ),
            const SizedBox(height: 24),

            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
              onPressed: result == null
                  ? null
                  : () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const MatchListScreen()),
                      ),
              icon: const Icon(Icons.people_outline),
              label: const Text('相性の良い人を見る（1〜5位）'),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DiagnosisScreen()),
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('もう一度診断する'),
            ),
          ],
        ),
      ),
    );
  }
}
