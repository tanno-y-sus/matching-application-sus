import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../matching/matcher.dart';
import '../models/dummy_user.dart';
import '../state/providers.dart';
import '../widgets/common.dart';
import 'user_detail_screen.dart';

/// SCR: 相性の良い人の一覧（1〜5位）
class MatchListScreen extends ConsumerWidget {
  const MatchListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(matchGroupsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('相性の良い人')),
      body: PhoneFrame(
        child: groupsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorView(message: 'データを読み込めませんでした\n$e'),
          data: (groups) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 8),
                child: Text('相性表で1位〜5位のタイプの人です。上ほど相性が良い順です。'),
              ),
              for (final g in groups) _GroupSection(group: g),
            ],
          ),
        ),
      ),
    );
  }
}

class _GroupSection extends StatelessWidget {
  const _GroupSection({required this.group});

  final MatchGroup group;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              RelationBadge(rank: group.relation.rank, label: group.relation.label),
              const SizedBox(width: 8),
              TypeBadge(group.partnerType),
            ],
          ),
          const SizedBox(height: 4),
          Text(group.relation.description, style: textTheme.bodySmall),
          const SizedBox(height: 8),
          if (group.users.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('このタイプの人はまだいません'),
              ),
            )
          else
            for (final u in group.users) _UserCard(user: u, group: group),
        ],
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  const _UserCard({required this.user, required this.group});

  final DummyUser user;
  final MatchGroup group;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: UserAvatar(nickname: user.nickname, type: user.type),
        title: Text(user.nickname, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(user.bio, maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => UserDetailScreen(user: user, relation: group.relation),
          ),
        ),
      ),
    );
  }
}
