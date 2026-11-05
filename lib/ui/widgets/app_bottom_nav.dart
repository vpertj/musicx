import 'package:flutter/material.dart';

import 'package:musicx/theme/musicx_style.dart';
import 'package:musicx/ui/icons.dart';

/// 底部主导航:三套主题各有一种形态。
///
/// - 纸墨红:纯文字导航(细线分隔 + 朱砂小点);
/// - 深海电台:玻璃悬浮 Dock(图标 + 标签,青色高亮);
/// - 奶油气泡:白色胶囊 Dock(圆形图标按钮,蜜桃色选中)。
///
/// 三种形态共享同一份语义(Semantics.selected + button),测试与读屏都按
/// 「发现 / 我的 / 设置」找到入口。
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({
    super.key,
    required this.index,
    required this.onSelect,
  });

  final int index;
  final ValueChanged<int> onSelect;

  static const _items = [
    (AppIcons.explore, AppIcons.exploreActive, '发现'),
    (AppIcons.libraryOutlined, AppIcons.library, '我的'),
    (AppIcons.settings, AppIcons.settingsActive, '设置'),
  ];

  @override
  Widget build(BuildContext context) {
    final ui = context.musicx;
    return switch (ui.style) {
      MusicxStyle.paper => _PaperNav(
        index: index,
        items: _items,
        onSelect: onSelect,
      ),
      MusicxStyle.deepSea => _DeepNav(
        index: index,
        items: _items,
        onSelect: onSelect,
      ),
      MusicxStyle.cream => _CreamNav(
        index: index,
        items: _items,
        onSelect: onSelect,
      ),
    };
  }
}

typedef _NavItem = (IconData, IconData, String);

class _PaperNav extends StatelessWidget {
  const _PaperNav({
    required this.index,
    required this.items,
    required this.onSelect,
  });

  final int index;
  final List<_NavItem> items;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final ui = context.musicx;
    return Material(
      color: ui.background,
      child: SafeArea(
        top: false,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: ui.line)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: index == i,
                    label: items[i].$3,
                    child: InkWell(
                      onTap: () => onSelect(i),
                      child: Center(
                        child: _label(context, i),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(BuildContext context, int i) {
    final ui = context.musicx;
    final selected = index == i;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Text(
          items[i].$3,
          style: TextStyle(
            fontSize: 11,
            letterSpacing: 2.2,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? ui.text : ui.muted,
          ),
        ),
        if (selected)
          Positioned(
            bottom: -7,
            child: Container(
              width: 3,
              height: 3,
              decoration: BoxDecoration(
                color: ui.accent,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}

class _DeepNav extends StatelessWidget {
  const _DeepNav({
    required this.index,
    required this.items,
    required this.onSelect,
  });

  final int index;
  final List<_NavItem> items;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final ui = context.musicx;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: ui.surface.withValues(alpha: .92),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: ui.line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .28),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: index == i,
                  label: items[i].$3,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    borderRadius: BorderRadius.circular(14),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            index == i ? items[i].$2 : items[i].$1,
                            size: 19,
                            color: index == i ? ui.accent : ui.muted,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            items[i].$3,
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: index == i
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: index == i ? ui.accent : ui.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CreamNav extends StatelessWidget {
  const _CreamNav({
    required this.index,
    required this.items,
    required this.onSelect,
  });

  final int index;
  final List<_NavItem> items;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final ui = context.musicx;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(
          color: ui.surface,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFC97F5E).withValues(alpha: .16),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: index == i,
                  label: items[i].$3,
                  child: InkWell(
                    onTap: () => onSelect(i),
                    borderRadius: BorderRadius.circular(20),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: index == i ? ui.accent : ui.surfaceAlt,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              index == i ? items[i].$2 : items[i].$1,
                              size: 16,
                              color: index == i ? ui.surface : ui.muted,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].$3,
                            style: TextStyle(
                              fontSize: 7,
                              fontWeight: index == i
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: index == i ? ui.accent : ui.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
