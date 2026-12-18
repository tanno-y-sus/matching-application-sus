import 'package:material_ui/material_ui.dart';

import '../models/personality.dart';
import '../theme/app_theme.dart';

/// タイプのバッジ（例: [ENFP]）。
class TypeBadge extends StatelessWidget {
  const TypeBadge(this.type, {super.key, this.large = false});

  final String type;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final color = TypeColors.of(type);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 16 : 10,
        vertical: large ? 6 : 3,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color),
      ),
      child: Text(
        type,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: large ? 28 : 13,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

/// 写真の代わりのアバター（タイプの色と、ニックネームの1文字目）。
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.nickname, required this.type, this.size = 48});

  final String nickname;
  final String type;
  final double size;

  @override
  Widget build(BuildContext context) {
    final color = TypeColors.of(type);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.55)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        nickname.characters.first,
        style: TextStyle(color: Colors.white, fontSize: size * 0.42, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// 関係のバッジ（例: 1位 双対関係）。
class RelationBadge extends StatelessWidget {
  const RelationBadge({super.key, required this.rank, required this.label});

  final int rank;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: rank == 1 ? scheme.primary : scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '$rank位 $label',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: rank == 1 ? scheme.onPrimary : scheme.onSecondaryContainer,
        ),
      ),
    );
  }
}

/// 1つの次元の割合バー（例: E 30% ━━━━━ 70% I）。
/// [compare] を渡すと、相手の値を細い線で重ねて表示する。
class DimensionBar extends StatelessWidget {
  const DimensionBar({
    super.key,
    required this.dimension,
    required this.percentages,
    required this.color,
    this.compare,
  });

  final Dimension dimension;
  final Map<String, int> percentages;
  final Color color;
  final Map<String, int>? compare;

  @override
  Widget build(BuildContext context) {
    final low = percentages[dimension.low] ?? 50;
    final high = percentages[dimension.high] ?? 50;
    final borderline = (low - high).abs() <= 10;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Text('${dimension.low} ${dimension.lowLabel}', style: textTheme.labelMedium),
              const Spacer(),
              if (borderline)
                Text('境界', style: textTheme.labelSmall?.copyWith(color: color)),
              const Spacer(),
              Text('${dimension.highLabel} ${dimension.high}', style: textTheme.labelMedium),
            ],
          ),
          const SizedBox(height: 4),
          LayoutBuilder(
            builder: (context, constraints) {
              final w = constraints.maxWidth;
              final cmpHigh = compare?[dimension.high];
              return SizedBox(
                height: 14,
                child: Stack(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    // 中央線
                    Positioned(
                      left: w / 2 - 1,
                      top: 0,
                      bottom: 0,
                      child: Container(width: 2, color: color.withValues(alpha: 0.35)),
                    ),
                    // 自分の位置
                    Positioned(
                      left: (w - 14) * high / 100,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                      ),
                    ),
                    if (cmpHigh != null)
                      Positioned(
                        left: (w - 4) * cmpHigh / 100,
                        top: -2,
                        bottom: -2,
                        child: Container(
                          width: 4,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.onSurface,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Text('$low%', style: textTheme.labelSmall),
              const Spacer(),
              Text('$high%', style: textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }
}

/// 画面幅が広いとき（Windows / Chrome）に、中身をスマホ幅に収める。
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: child,
      ),
    );
  }
}

/// 読み込み失敗時の表示。
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: const Text('もう一度試す')),
            ],
          ],
        ),
      ),
    );
  }
}
