import 'package:material_ui/material_ui.dart';

/// 4グループの配色（UI/UXデザインガイドより、オリジナルの配色）。
class TypeColors {
  static const nf = Color(0xFFF2836B); // コーラル（理想主義）
  static const nt = Color(0xFF5B6CD9); // インディゴ（分析）
  static const sj = Color(0xFF6FAE8E); // セージ（守護）
  static const sp = Color(0xFFE5B53F); // マスタード（探検）

  static Color of(String type) {
    if (type[1] == 'N') return type[2] == 'T' ? nt : nf;
    return type[3] == 'J' ? sj : sp;
  }

  static String groupLabel(String type) {
    if (type[1] == 'N') return type[2] == 'T' ? '分析家' : '理想主義';
    return type[3] == 'J' ? '守護者' : '探検家';
  }
}

class AppTheme {
  static const _seed = Color(0xFFF2836B);

  static ThemeData light() => _build(Brightness.light, const Color(0xFFFAF7F2));

  static ThemeData dark() => _build(Brightness.dark, const Color(0xFF1B1A1F));

  static ThemeData _build(Brightness brightness, Color background) {
    final scheme = ColorScheme.fromSeed(
      seedColor: _seed,
      brightness: brightness,
      surface: background,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      cardTheme: CardThemeData(
        elevation: 0,
        color: scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      appBarTheme: AppBarTheme(backgroundColor: background, centerTitle: true),
    );
  }
}
