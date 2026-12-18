import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/compatibility.dart';
import '../models/dummy_user.dart';
import '../models/personality.dart';
import '../state/providers.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// SCR: 相手の詳細
class UserDetailScreen extends ConsumerWidget {
  const UserDetailScreen({super.key, required this.user, required this.relation});

  final DummyUser user;
  final Relation relation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(resultProvider);
    final textTheme = Theme.of(context).textTheme;
    final color = TypeColors.of(user.type);

    return Scaffold(
      appBar: AppBar(title: Text(user.nickname)),
      body: PhoneFrame(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Center(child: UserAvatar(nickname: user.nickname, type: user.type, size: 96)),
            const SizedBox(height: 12),
            Center(
              child: Text(user.nickname,
                  style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 8),
            Center(
              child: Wrap(
                spacing: 8,
                children: [
                  TypeBadge(user.type),
                  RelationBadge(rank: relation.rank, label: relation.label),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('あなたとの関係', style: textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Text('${relation.label}：${relation.description}'),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('自己紹介', style: textTheme.titleSmall),
                    const SizedBox(height: 6),
                    Text(user.bio, style: const TextStyle(height: 1.7)),
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('性格の傾向', style: textTheme.titleSmall),
                    if (me != null)
                      Text('● ${user.nickname}さん　▍あなた', style: textTheme.bodySmall),
                    const SizedBox(height: 6),
                    for (final d in Dimension.values)
                      DimensionBar(
                        dimension: d,
                        percentages: user.percentages,
                        color: color,
                        compare: me?.percentages,
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '※ PoC用の架空のユーザーです。お試しトークの相手は、ホームの「自動マッチング」で自動的に決まります。',
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
