import 'package:flutter/material.dart';

/// 三套可选界面主题。
///
/// 每套主题不只是换色:圆角、字体、控件形状与首页/播放页的排版都由
/// [MusicxThemeData] 驱动。配色沿用设计稿:
///   - paper  纸墨红:暖纸底 + 朱砂 + 竹青,编辑式大标题;
///   - deepSea 深海电台:深墨蓝 + 磷光青 + 星紫,深色玻璃;
///   - cream  奶油气泡:奶油底 + 蜜桃 + 莓果,圆润卡片。
enum MusicxStyle { paper, deepSea, cream }

extension MusicxStyleX on MusicxStyle {
  /// settings.json 里的持久化值。名字改了会丢用户选择,不要随便动。
  String get storageKey => switch (this) {
    MusicxStyle.paper => 'paper',
    MusicxStyle.deepSea => 'deepSea',
    MusicxStyle.cream => 'cream',
  };

  String get label => switch (this) {
    MusicxStyle.paper => '纸墨红',
    MusicxStyle.deepSea => '深海电台',
    MusicxStyle.cream => '奶油气泡',
  };

  String get tagline => switch (this) {
    MusicxStyle.paper => '暖纸底 · 朱砂点缀 · 编辑式排版',
    MusicxStyle.deepSea => '深海蓝 · 磷光青 · 玻璃浮层',
    MusicxStyle.cream => '奶油底 · 蜜桃莓果 · 圆润卡片',
  };
}

/// 从持久化值解析主题;未知值回落纸墨红(默认)。
MusicxStyle musicxStyleFromName(String? name) => switch (name) {
  'deepSea' => MusicxStyle.deepSea,
  'cream' => MusicxStyle.cream,
  _ => MusicxStyle.paper,
};

/// 主题选择器展示用的静态信息(不依赖 BuildContext)。
class MusicxStyleInfo {
  const MusicxStyleInfo({required this.style, required this.swatches});

  final MusicxStyle style;
  final List<Color> swatches;
}

const List<MusicxStyleInfo> musicxStyleCatalog = [
  MusicxStyleInfo(
    style: MusicxStyle.paper,
    swatches: [
      Color(0xFFF6F1E7),
      Color(0xFFC63F2E),
      Color(0xFF4F5F49),
      Color(0xFF1D1A16),
    ],
  ),
  MusicxStyleInfo(
    style: MusicxStyle.deepSea,
    swatches: [
      Color(0xFF070D18),
      Color(0xFF4FD8C8),
      Color(0xFF8A7CF7),
      Color(0xFFE8F0FF),
    ],
  ),
  MusicxStyleInfo(
    style: MusicxStyle.cream,
    swatches: [
      Color(0xFFFFF7EF),
      Color(0xFFFF7A59),
      Color(0xFFF76F8E),
      Color(0xFF3A2E2A),
    ],
  ),
];

/// 一套主题的完整 token。
///
/// [ColorScheme] 覆盖不到的部分(第二点缀色、细线、迷你播放条、展示字体、
/// 圆角档位)放在这里,页面通过 `context.musicx` 读取。
@immutable
class MusicxThemeData extends ThemeExtension<MusicxThemeData> {
  const MusicxThemeData({
    required this.style,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accent2,
    required this.line,
    required this.miniBackground,
    required this.miniForeground,
    required this.displayFontFamily,
    required this.cardRadius,
    required this.controlRadius,
    required this.pillRadius,
    required this.isDark,
  });

  final MusicxStyle style;
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color text;
  final Color muted;
  final Color accent;
  final Color accent2;
  final Color line;
  final Color miniBackground;
  final Color miniForeground;

  /// 纸墨红的大标题用宋体;其余主题为 null(系统无衬线)。
  final String? displayFontFamily;

  final double cardRadius;
  final double controlRadius;
  final double pillRadius;
  final bool isDark;

  bool get isPaper => style == MusicxStyle.paper;
  bool get isDeepSea => style == MusicxStyle.deepSea;
  bool get isCream => style == MusicxStyle.cream;

  /// 徽标/头像等装饰用渐变。
  LinearGradient get accentGradient => LinearGradient(
    colors: switch (style) {
      MusicxStyle.paper => const [Color(0xFFC63F2E), Color(0xFFA93728)],
      MusicxStyle.deepSea => const [Color(0xFF4FD8C8), Color(0xFF8A7CF7)],
      MusicxStyle.cream => const [Color(0xFFFF7A59), Color(0xFFF76F8E)],
    },
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  LinearGradient get softGradient => LinearGradient(
    colors: switch (style) {
      MusicxStyle.paper => const [Color(0xFFD9553F), Color(0xFFC63F2E)],
      MusicxStyle.deepSea => const [Color(0xFF8A7CF7), Color(0xFF4FD8C8)],
      MusicxStyle.cream => const [Color(0xFFF76F8E), Color(0xFFFF7A59)],
    },
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  @override
  MusicxThemeData copyWith({
    MusicxStyle? style,
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? text,
    Color? muted,
    Color? accent,
    Color? accent2,
    Color? line,
    Color? miniBackground,
    Color? miniForeground,
    String? displayFontFamily,
    double? cardRadius,
    double? controlRadius,
    double? pillRadius,
    bool? isDark,
  }) {
    return MusicxThemeData(
      style: style ?? this.style,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      text: text ?? this.text,
      muted: muted ?? this.muted,
      accent: accent ?? this.accent,
      accent2: accent2 ?? this.accent2,
      line: line ?? this.line,
      miniBackground: miniBackground ?? this.miniBackground,
      miniForeground: miniForeground ?? this.miniForeground,
      displayFontFamily: displayFontFamily ?? this.displayFontFamily,
      cardRadius: cardRadius ?? this.cardRadius,
      controlRadius: controlRadius ?? this.controlRadius,
      pillRadius: pillRadius ?? this.pillRadius,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  MusicxThemeData lerp(ThemeExtension<MusicxThemeData>? other, double t) {
    if (other is! MusicxThemeData) return this;
    return MusicxThemeData(
      style: t < .5 ? style : other.style,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      text: Color.lerp(text, other.text, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accent2: Color.lerp(accent2, other.accent2, t)!,
      line: Color.lerp(line, other.line, t)!,
      miniBackground: Color.lerp(miniBackground, other.miniBackground, t)!,
      miniForeground: Color.lerp(miniForeground, other.miniForeground, t)!,
      displayFontFamily: t < .5 ? displayFontFamily : other.displayFontFamily,
      cardRadius: cardRadius + (other.cardRadius - cardRadius) * t,
      controlRadius: controlRadius + (other.controlRadius - controlRadius) * t,
      pillRadius: pillRadius + (other.pillRadius - pillRadius) * t,
      isDark: t < .5 ? isDark : other.isDark,
    );
  }
}

/// 页面里读取当前主题 token: `context.musicx`。
extension MusicxThemeContext on BuildContext {
  MusicxThemeData get musicx =>
      Theme.of(this).extension<MusicxThemeData>() ?? _fallbackPaper;
}

class _Palette {
  const _Palette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accent2,
    required this.onAccent,
    required this.onAccent2,
    required this.line,
    required this.miniBg,
    required this.miniFg,
    required this.isDark,
    required this.cardRadius,
    required this.controlRadius,
    required this.pillRadius,
    this.displayFontFamily,
  });

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color text;
  final Color muted;
  final Color accent;
  final Color accent2;
  final Color onAccent;
  final Color onAccent2;
  final Color line;
  final Color miniBg;
  final Color miniFg;
  final bool isDark;
  final double cardRadius;
  final double controlRadius;
  final double pillRadius;
  final String? displayFontFamily;
}

const _paper = _Palette(
  background: Color(0xFFF6F1E7),
  surface: Color(0xFFFFFDF8),
  surfaceAlt: Color(0xFFEFE7D8),
  text: Color(0xFF1D1A16),
  muted: Color(0xFF6E6458),
  accent: Color(0xFFC63F2E),
  accent2: Color(0xFF4F5F49),
  onAccent: Colors.white,
  onAccent2: Colors.white,
  line: Color(0xFFE3DACB),
  miniBg: Color(0xFF1D1A16),
  miniFg: Color(0xFFF6F1E7),
  isDark: false,
  cardRadius: 6,
  controlRadius: 4,
  pillRadius: 2,
  displayFontFamily: 'Songti SC',
);

const _deepSea = _Palette(
  background: Color(0xFF070D18),
  surface: Color(0xFF111C2E),
  surfaceAlt: Color(0xFF16243A),
  text: Color(0xFFE8F0FF),
  muted: Color(0xFF8CA0BE),
  accent: Color(0xFF4FD8C8),
  accent2: Color(0xFF8A7CF7),
  onAccent: Color(0xFF071018),
  onAccent2: Color(0xFF0B1020),
  line: Color(0xFF22334D),
  miniBg: Color(0xFF111C2E),
  miniFg: Color(0xFFE8F0FF),
  isDark: true,
  cardRadius: 18,
  controlRadius: 13,
  pillRadius: 999,
);

const _cream = _Palette(
  background: Color(0xFFFFF7EF),
  surface: Color(0xFFFFFFFF),
  surfaceAlt: Color(0xFFFFF1E7),
  text: Color(0xFF3A2E2A),
  muted: Color(0xFF7A6960),
  accent: Color(0xFFE8603D),
  accent2: Color(0xFFF76F8E),
  onAccent: Colors.white,
  onAccent2: Colors.white,
  line: Color(0xFFF1E3D6),
  miniBg: Color(0xFFFFFFFF),
  miniFg: Color(0xFF3A2E2A),
  isDark: false,
  cardRadius: 22,
  controlRadius: 16,
  pillRadius: 999,
);

_Palette _paletteOf(MusicxStyle style) => switch (style) {
  MusicxStyle.paper => _paper,
  MusicxStyle.deepSea => _deepSea,
  MusicxStyle.cream => _cream,
};

final MusicxThemeData _fallbackPaper = _extOf(MusicxStyle.paper);

MusicxThemeData _extOf(MusicxStyle style) {
  final p = _paletteOf(style);
  return MusicxThemeData(
    style: style,
    background: p.background,
    surface: p.surface,
    surfaceAlt: p.surfaceAlt,
    text: p.text,
    muted: p.muted,
    accent: p.accent,
    accent2: p.accent2,
    line: p.line,
    miniBackground: p.miniBg,
    miniForeground: p.miniFg,
    displayFontFamily: p.displayFontFamily,
    cardRadius: p.cardRadius,
    controlRadius: p.controlRadius,
    pillRadius: p.pillRadius,
    isDark: p.isDark,
  );
}

/// 构建一套主题的 ThemeData。
ThemeData buildMusicxTheme(MusicxStyle style) {
  final p = _paletteOf(style);
  final brightness = p.isDark ? Brightness.dark : Brightness.light;
  final ext = _extOf(style);

  final scheme = ColorScheme(
    brightness: brightness,
    primary: p.accent,
    onPrimary: p.onAccent,
    secondary: p.accent2,
    onSecondary: p.onAccent2,
    error: p.isDark ? const Color(0xFFFF6B81) : const Color(0xFFD63A5B),
    onError: Colors.white,
    surface: p.surface,
    onSurface: p.text,
    onSurfaceVariant: p.muted,
    outline: p.muted,
    outlineVariant: p.line,
    surfaceContainerLowest: p.surface,
    surfaceContainerLow: p.surface,
    surfaceContainer: p.surface,
    surfaceContainerHigh: p.surfaceAlt,
    surfaceContainerHighest: p.surfaceAlt,
    primaryContainer: _soft(p.accent, p.isDark),
    onPrimaryContainer: p.accent,
    secondaryContainer: _soft(p.accent2, p.isDark),
    onSecondaryContainer: p.accent2,
    surfaceTint: Colors.transparent,
    shadow: Colors.black,
    scrim: Colors.black,
  );

  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.background,
    splashFactory: InkSparkle.splashFactory,
  );

  final textTheme = _buildTextTheme(base.textTheme, p);

  InputDecorationTheme inputTheme;
  if (style == MusicxStyle.paper) {
    inputTheme = InputDecorationTheme(
      filled: false,
      hintStyle: TextStyle(color: p.muted),
      prefixIconColor: p.muted,
      suffixIconColor: p.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 2, vertical: 10),
      border: UnderlineInputBorder(borderSide: BorderSide(color: p.line)),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: p.line)),
      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: p.accent, width: 1.2)),
    );
  } else if (style == MusicxStyle.deepSea) {
    inputTheme = InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceAlt.withValues(alpha: .72),
      hintStyle: TextStyle(color: p.muted),
      prefixIconColor: p.muted,
      suffixIconColor: p.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.controlRadius),
        borderSide: BorderSide(color: p.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.controlRadius),
        borderSide: BorderSide(color: p.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.controlRadius),
        borderSide: BorderSide(color: p.accent, width: 1.2),
      ),
    );
  } else {
    inputTheme = InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      hintStyle: TextStyle(color: p.muted),
      prefixIconColor: p.muted,
      suffixIconColor: p.muted,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.controlRadius),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.controlRadius),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(p.controlRadius),
        borderSide: BorderSide(color: p.accent, width: 1.2),
      ),
    );
  }

  return base.copyWith(
    textTheme: textTheme,
    extensions: <ThemeExtension<dynamic>>[ext],
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: IconThemeData(color: p.text),
      titleTextStyle: (style == MusicxStyle.paper
              ? textTheme.headlineSmall
              : textTheme.titleLarge)
          ?.copyWith(color: p.text, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(p.cardRadius),
      ),
    ),
    inputDecorationTheme: inputTheme,
    chipTheme: ChipThemeData(
      backgroundColor: p.surfaceAlt,
      side: BorderSide.none,
      labelStyle: TextStyle(
        color: p.text,
        fontSize: 13,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(style == MusicxStyle.paper ? 3 : 999),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: p.text),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: p.accent),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.accent,
        foregroundColor: p.onAccent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(p.controlRadius),
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: p.surfaceAlt,
      contentTextStyle: TextStyle(color: p.text),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(p.controlRadius),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      modalBackgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(style == MusicxStyle.paper ? 8 : 26),
        ),
      ),
      showDragHandle: true,
      dragHandleColor: p.muted.withValues(alpha: .5),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(p.cardRadius + 4),
      ),
      titleTextStyle: textTheme.titleLarge?.copyWith(
        color: p.text,
        fontWeight: FontWeight.w700,
      ),
      contentTextStyle: textTheme.bodyMedium?.copyWith(
        color: p.text.withValues(alpha: .82),
        height: 1.5,
      ),
    ),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(iconColor: p.muted, textColor: p.text),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.accent,
      linearTrackColor: p.surfaceAlt,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.accent,
      inactiveTrackColor: p.surfaceAlt,
      thumbColor: p.accent,
      overlayColor: p.accent.withValues(alpha: .16),
    ),
    badgeTheme: BadgeThemeData(
      backgroundColor: p.accent,
      textColor: p.onAccent,
    ),
  );
}

Color _soft(Color c, bool isDark) =>
    isDark ? c.withValues(alpha: .16) : c.withValues(alpha: .12);

TextTheme _buildTextTheme(TextTheme base, _Palette p) {
  var theme = base.apply(bodyColor: p.text, displayColor: p.text);
  final family = p.displayFontFamily;
  if (family != null) {
    TextStyle? display(TextStyle? s) => s?.copyWith(
      fontFamily: family,
      fontFamilyFallback: const [
        'Noto Serif CJK SC',
        'Noto Serif SC',
        'Source Han Serif SC',
        'serif',
      ],
    );
    theme = theme.copyWith(
      displayLarge: display(theme.displayLarge),
      displayMedium: display(theme.displayMedium),
      displaySmall: display(theme.displaySmall),
      headlineLarge: display(theme.headlineLarge),
      headlineMedium: display(theme.headlineMedium),
      headlineSmall: display(theme.headlineSmall),
      titleLarge: display(theme.titleLarge),
      titleMedium: display(theme.titleMedium),
    );
  }
  return theme;
}
