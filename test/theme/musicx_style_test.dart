import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicx/theme/musicx_style.dart';

void main() {
  test('三套主题目录完整,持久化键稳定', () {
    expect(
      musicxStyleCatalog.map((e) => e.style).toList(),
      [MusicxStyle.paper, MusicxStyle.deepSea, MusicxStyle.cream],
    );
    expect(MusicxStyle.paper.storageKey, 'paper');
    expect(MusicxStyle.deepSea.storageKey, 'deepSea');
    expect(MusicxStyle.cream.storageKey, 'cream');
    expect(musicxStyleFromName('deepSea'), MusicxStyle.deepSea);
    expect(musicxStyleFromName('cream'), MusicxStyle.cream);
    expect(musicxStyleFromName('unknown'), MusicxStyle.paper);
    expect(musicxStyleFromName(null), MusicxStyle.paper);
  });

  test('纸墨红:暖纸底 / 宋体大标题 / 小圆角', () {
    final theme = buildMusicxTheme(MusicxStyle.paper);
    final ui = theme.extension<MusicxThemeData>()!;
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFF6F1E7));
    expect(theme.colorScheme.primary, const Color(0xFFC63F2E));
    expect(theme.colorScheme.surface, const Color(0xFFFFFDF8));
    expect(ui.style, MusicxStyle.paper);
    expect(ui.isDark, isFalse);
    expect(ui.displayFontFamily, isNotNull, reason: '纸墨红的大标题必须是宋体');
    expect(ui.cardRadius, 6);
    expect(ui.pillRadius, 2);
  });

  test('深海电台:深色 / 磷光青 / 大圆角', () {
    final theme = buildMusicxTheme(MusicxStyle.deepSea);
    final ui = theme.extension<MusicxThemeData>()!;
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, const Color(0xFF070D18));
    expect(theme.colorScheme.primary, const Color(0xFF4FD8C8));
    expect(theme.colorScheme.secondary, const Color(0xFF8A7CF7));
    expect(ui.isDark, isTrue);
    expect(ui.displayFontFamily, isNull);
    expect(ui.cardRadius, 18);
    expect(ui.pillRadius, 999);
  });

  test('奶油气泡:奶油底 / 蜜桃 / 圆润卡片', () {
    final theme = buildMusicxTheme(MusicxStyle.cream);
    final ui = theme.extension<MusicxThemeData>()!;
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFFFF7EF));
    expect(theme.colorScheme.primary, const Color(0xFFE8603D));
    expect(theme.colorScheme.secondary, const Color(0xFFF76F8E));
    expect(ui.isDark, isFalse);
    expect(ui.cardRadius, 22);
    expect(ui.pillRadius, 999);
  });

  test('三套主题的卡片底色都与页面底色分层', () {
    for (final style in MusicxStyle.values) {
      final theme = buildMusicxTheme(style);
      final ui = theme.extension<MusicxThemeData>()!;
      expect(
        ui.surface,
        isNot(ui.background),
        reason: '${style.label} 的卡片与页面底色不能同色',
      );
      expect(ui.accent, isNot(ui.accent2), reason: '${style.label} 需要第二点缀色');
    }
  });
}
