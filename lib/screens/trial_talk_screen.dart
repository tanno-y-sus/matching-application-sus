import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../state/providers.dart';
import '../talk/bot_partner.dart';
import '../talk/talk_models.dart';
import '../talk/talk_providers.dart';
import '../widgets/common.dart';
import 'survey_screen.dart';

/// SCR: お試しトーク
///
/// - 10分のテキスト会話（Q13）。残り1分で「あと1分」、時間切れでアンケートへ
/// - 「💡 お題」ボタンで、関係に合ったお題を3枚出す（Q14）
/// - 60秒どちらも発言しないと、お題ボタンが光る（Q15）
/// - 退出・ブロックができる（Q13）
class TrialTalkScreen extends ConsumerStatefulWidget {
  const TrialTalkScreen({super.key, required this.partner});

  final TalkPartner partner;

  @override
  ConsumerState<TrialTalkScreen> createState() => _TrialTalkScreenState();
}

class _TrialTalkScreenState extends ConsumerState<TrialTalkScreen>
    with SingleTickerProviderStateMixin {
  final _messages = <TalkMessage>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _pendingReplies = <Timer>[];
  late final BotPartner _bot;
  late final AnimationController _glow;
  Timer? _tick;
  late Duration _remaining;
  /// 最後の発言からの秒数（1秒ごとに数える。端末の時計には頼らない）
  int _silentSeconds = 0;
  bool _hintGlowing = false;
  bool _warnedLastMinute = false;
  bool _ended = false;

  @override
  void initState() {
    super.initState();
    final config = ref.read(talkConfigProvider);
    _bot = BotPartner(widget.partner.user, random: ref.read(randomProvider));
    _remaining = config.talkDuration;
    _glow = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _onTick());
    _scheduleBot(_bot.greeting());
  }

  @override
  void dispose() {
    _tick?.cancel();
    for (final t in _pendingReplies) {
      t.cancel();
    }
    _glow.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---- 時間の管理 ----

  void _onTick() {
    if (!mounted || _ended) return;
    final config = ref.read(talkConfigProvider);
    setState(() => _remaining -= const Duration(seconds: 1));

    // 入力欄をふさがないよう、SnackBar ではなくチャットの流れに案内を出す
    if (!_warnedLastMinute && _remaining <= config.lastMinuteWarning) {
      _warnedLastMinute = true;
      setState(() => _messages.add(TalkMessage(
            fromMe: false,
            system: true,
            text: '⏰ あと${_formatLimit(config.lastMinuteWarning)}です',
            at: DateTime.now(),
          )));
      _scrollToEnd();
    }
    if (_remaining <= Duration.zero) {
      _finish(TalkEndReason.timeUp);
      return;
    }
    _silentSeconds++;
    final silent = Duration(seconds: _silentSeconds) >= config.silenceHint;
    if (silent != _hintGlowing) {
      setState(() => _hintGlowing = silent);
      silent ? _glow.repeat(reverse: true) : (_glow..stop()..value = 0);
    }
  }

  void _touchActivity() {
    _silentSeconds = 0;
    if (_hintGlowing) {
      _hintGlowing = false;
      _glow
        ..stop()
        ..value = 0;
    }
  }

  // ---- メッセージ ----

  void _send(String text) {
    final t = text.trim();
    if (t.isEmpty || _ended) return;
    setState(() {
      _messages.add(TalkMessage(fromMe: true, text: t, at: DateTime.now()));
      _touchActivity();
    });
    _input.clear();
    _scrollToEnd();
    _scheduleBot(_bot.replyTo(t));
  }

  void _scheduleBot(String reply) {
    final delay = ref.read(talkConfigProvider).botReplyDelay;
    _pendingReplies.add(Timer(delay, () {
      if (!mounted || _ended) return;
      setState(() {
        _messages.add(TalkMessage(fromMe: false, text: reply, at: DateTime.now()));
        _touchActivity();
      });
      _scrollToEnd();
    }));
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ---- お題 ----

  Future<void> _openTopics() async {
    final topics = ref.read(topicsProvider).value;
    if (topics == null) return; // まだ読み込み中
    final pool = [...?topics[widget.partner.relation.key]]..shuffle(ref.read(randomProvider));
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (_) => _TopicSheet(pool: pool),
    );
    if (picked != null) _send('${BotPartner.topicPrefix}$picked');
  }

  // ---- 終了 ----

  void _finish(TalkEndReason reason) {
    if (_ended) return;
    _ended = true;
    _tick?.cancel();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SurveyScreen(
          partner: widget.partner,
          bot: _bot,
          myMessageCount: _messages.where((m) => m.fromMe).length,
          endedBy: reason,
        ),
      ),
    );
  }

  Future<void> _confirmLeave() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('トークを退出しますか？'),
        content: const Text('退出すると、アンケートに進みます。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('続ける')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('退出する')),
        ],
      ),
    );
    if (ok == true && mounted) _finish(TalkEndReason.left);
  }

  Future<void> _confirmBlock() async {
    final name = widget.partner.user.nickname;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$nameさんをブロックしますか？'),
        content: const Text('トークを終了し、今後この人とはマッチしません。一覧にも表示されなくなります。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('やめる')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('ブロックする')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _ended = true;
    _tick?.cancel();
    ref.read(blockedProvider.notifier).block(widget.partner.user.id);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text('$nameさんをブロックしました')));
  }

  // ---- 画面 ----

  @override
  Widget build(BuildContext context) {
    final p = widget.partner;
    final scheme = Theme.of(context).colorScheme;
    ref.watch(topicsProvider); // お題の読み込みを始めておく
    final lastMinute = _remaining <= ref.watch(talkConfigProvider).lastMinuteWarning;
    final mm = _remaining.inMinutes.toString().padLeft(2, '0');
    final ss = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: '退出',
            icon: const Icon(Icons.logout),
            onPressed: _confirmLeave,
          ),
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              UserAvatar(nickname: p.user.nickname, type: p.user.type, size: 32),
              const SizedBox(width: 8),
              Flexible(child: Text(p.user.nickname, overflow: TextOverflow.ellipsis)),
            ],
          ),
          actions: [
            Center(
              child: Text(
                '⏱ $mm:$ss',
                key: const ValueKey('talk_timer'),
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: lastMinute ? scheme.error : null,
                ),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'メニュー',
              onSelected: (v) => v == 'block' ? _confirmBlock() : _confirmLeave(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'leave', child: Text('退出する')),
                PopupMenuItem(value: 'block', child: Text('ブロックする')),
              ],
            ),
          ],
        ),
        body: PhoneFrame(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Wrap(
                  spacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    TypeBadge(p.user.type),
                    RelationBadge(rank: p.relation.rank, label: p.relation.label),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _SystemNote(
                      text: '話題に困ったら 💡 お題ボタンを使ってね\n（制限時間 ${_formatLimit(ref.read(talkConfigProvider).talkDuration)}）',
                    ),
                    for (final m in _messages)
                      m.system ? _SystemNote(text: m.text) : _Bubble(message: m),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                  child: Row(
                    children: [
                      ScaleTransition(
                        scale: Tween(begin: 1.0, end: 1.2).animate(_glow),
                        child: IconButton.filledTonal(
                          key: const ValueKey('topic_button'),
                          tooltip: 'お題',
                          style: _hintGlowing
                              ? IconButton.styleFrom(
                                  backgroundColor: scheme.primary,
                                  foregroundColor: scheme.onPrimary,
                                )
                              : null,
                          onPressed: _openTopics,
                          icon: const Text('💡', style: TextStyle(fontSize: 20)),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: TextField(
                          controller: _input,
                          minLines: 1,
                          maxLines: 4,
                          textInputAction: TextInputAction.send,
                          onSubmitted: _send,
                          decoration: const InputDecoration(
                            hintText: 'メッセージを入力',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: '送信',
                        icon: const Icon(Icons.send),
                        onPressed: () => _send(_input.text),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _formatLimit(Duration d) =>
    d.inSeconds % 60 == 0 ? '${d.inMinutes}分' : '${d.inSeconds}秒';

class _TopicSheet extends StatefulWidget {
  const _TopicSheet({required this.pool});

  final List<String> pool;

  @override
  State<_TopicSheet> createState() => _TopicSheetState();
}

class _TopicSheetState extends State<_TopicSheet> {
  int _offset = 0;

  @override
  Widget build(BuildContext context) {
    final n = widget.pool.length;
    final shown = [for (var i = 0; i < 3 && i < n; i++) widget.pool[(_offset + i) % n]];
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('💡 お題を選んで送る', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            for (final t in shown)
              Card(
                child: ListTile(
                  title: Text(t),
                  trailing: const Icon(Icons.send),
                  onTap: () => Navigator.pop(context, t),
                ),
              ),
            TextButton.icon(
              onPressed: () => setState(() => _offset += 3),
              icon: const Icon(Icons.refresh),
              label: const Text('引き直す'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final TalkMessage message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final me = message.fromMe;
    return Align(
      alignment: me ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: me ? scheme.primary : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(message.text, style: TextStyle(color: me ? scheme.onPrimary : scheme.onSurface)),
      ),
    );
  }
}

class _SystemNote extends StatelessWidget {
  const _SystemNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}
