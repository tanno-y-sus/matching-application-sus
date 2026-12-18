import 'package:material_ui/material_ui.dart';

import '../widgets/common.dart';
import 'about_screen.dart';
import 'nickname_screen.dart';

/// SCR: ようこそ
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: PhoneFrame(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Spacer(),
                const Text('🌱', style: TextStyle(fontSize: 64)),
                const SizedBox(height: 16),
                Text('Soulmatch', style: textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('性格から始まり、顔はあとから。', style: textTheme.titleMedium),
                const SizedBox(height: 24),
                Text(
                  '32問の性格診断で、あなたのタイプを見つけます。\n'
                  '相性表で相性の良いタイプの人を紹介します。\n'
                  '写真や年収ではなく、性格で話し相手を見つけましょう。',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(height: 1.8),
                ),
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const NicknameScreen()),
                    ),
                    child: const Text('はじめる'),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                  child: const Text('このアプリについて'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
