import 'package:flutter/material.dart';

import 'package:musicx/ui/tokens.dart';
import 'package:musicx/theme/musicx_style.dart';

/// 全局统一芯片(选择类)。
///
/// 为什么抽出来:此前 5 处各写各的 —— 圆角 18/20 混用、行高 52、还有的地方把
/// `♥ / ⬇ / ＋` 当图标塞进文案(emoji 的字体度量与正文字体不同,同屏并列时
/// 高低不齐,一眼就看出「乱」)。这里统一到 token:
/// 高度 [AppSize.chipHeight]、圆角 [AppRadius.chip]、内边距 [AppSpacing.md]、
/// 图标 [AppSize.iconSmall];选中态用品牌红实底,未选中用白卡 + 细描边。
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.selectedIcon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// 未选中时显示的图标(可选)。
  final IconData? icon;

  /// 选中时显示的图标;不传则沿用 [icon]。
  final IconData? selectedIcon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ui = context.musicx;
    final leading = selected ? (selectedIcon ?? icon) : icon;
    final radius = ui.isPaper ? 3.0 : ui.pillRadius;
    final foreground = selected ? scheme.onPrimary : ui.muted;
    return Material(
      color: selected ? scheme.primary : scheme.surface,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          height: AppSize.chipHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            // 未选中加一道极细描边:浅色主题下灰底 + 白卡也能看清边界。
            border: selected
                ? null
                : Border.all(color: ui.line, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[
                Icon(
                  leading,
                  size: AppSize.iconSmall,
                  color: foreground,
                ),
                const SizedBox(width: AppSpacing.xs + 2),
              ],
              Text(
                label,
                style: textTheme.labelMedium?.copyWith(
                  fontSize: AppText.rowSubtitle,
                  color: foreground,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
