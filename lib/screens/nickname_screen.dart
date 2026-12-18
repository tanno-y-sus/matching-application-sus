import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import '../widgets/common.dart';
import 'diagnosis_screen.dart';

/// SCR: ニックネーム入力
class NicknameScreen extends ConsumerStatefulWidget {
  const NicknameScreen({super.key});

  @override
  ConsumerState<NicknameScreen> createState() => _NicknameScreenState();
}

class _NicknameScreenState extends ConsumerState<NicknameScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nickname;
  late final TextEditingController _bio;

  @override
  void initState() {
    super.initState();
    final profile = ref.read(profileProvider);
    _nickname = TextEditingController(text: profile?.nickname ?? '');
    _bio = TextEditingController(text: profile?.bio ?? '');
  }

  @override
  void dispose() {
    _nickname.dispose();
    _bio.dispose();
    super.dispose();
  }

  void _next() {
    if (!_formKey.currentState!.validate()) return;
    ref.read(profileProvider.notifier).save(
          Profile(nickname: _nickname.text.trim(), bio: _bio.text.trim()),
        );
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DiagnosisScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('プロフィール')),
      body: PhoneFrame(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text('ニックネームだけで使えます。本名・連絡先・写真は入力しないでください。'),
              const SizedBox(height: 24),
              TextFormField(
                controller: _nickname,
                maxLength: 20,
                decoration: const InputDecoration(
                  labelText: 'ニックネーム（必須）',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'ニックネームを入力してください' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _bio,
                maxLength: 200,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: '自己紹介（任意）',
                  hintText: '好きなこと、休日の過ごし方など',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                onPressed: _next,
                child: const Text('性格診断へ進む'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
