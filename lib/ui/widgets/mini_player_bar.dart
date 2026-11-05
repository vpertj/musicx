import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:musicx/ui/icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musicx/core/player/player_controller.dart';
import 'package:musicx/theme/musicx_style.dart';
import 'package:musicx/ui/widgets/artwork_view.dart';

/// 底部常驻迷你播放条:封面 + 歌名/歌手 + 播放暂停 + 播放进度。
/// 点击封面/歌名区域展开全屏播放器。
///
/// 三套主题三种形态:
///   - 纸墨红:墨色通栏 + 顶部朱砂细线;
///   - 深海电台:玻璃胶囊浮层 + 青色进度;
///   - 奶油气泡:白色胶囊 + 封面外圈的进度环。
class MiniPlayerBar extends ConsumerWidget {
  const MiniPlayerBar({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerControllerProvider);
    final song = state.current;
    if (song == null) return const SizedBox.shrink();

    final progress = state.duration.inMilliseconds > 0
        ? (state.position.inMilliseconds / state.duration.inMilliseconds).clamp(
            0.0,
            1.0,
          )
        : 0.0;
    final ui = context.musicx;

    return switch (ui.style) {
      MusicxStyle.paper => _PaperMiniBar(
        state: state,
        progress: progress,
        onOpen: onOpen,
      ),
      MusicxStyle.deepSea => _DeepMiniBar(
        state: state,
        progress: progress,
        onOpen: onOpen,
      ),
      MusicxStyle.cream => _CreamMiniBar(
        state: state,
        progress: progress,
        onOpen: onOpen,
      ),
    };
  }

  /// 按点击横向位置跳转播放进度。
  /// [width] 为迷你条实际宽度(桌面端侧边栏旁会小于屏幕宽)。
  static void _seekTo(
    BuildContext context,
    WidgetRef ref,
    double dx,
    double width,
  ) {
    final state = ref.read(playerControllerProvider);
    if (width <= 0 || state.duration.inMilliseconds <= 0) return;
    final fraction = (dx / width).clamp(0.0, 1.0);
    ref
        .read(playerControllerProvider.notifier)
        .seek(
          Duration(
            milliseconds: (state.duration.inMilliseconds * fraction).round(),
          ),
        );
  }

  static String _fmt(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}

Widget _playPause(
  BuildContext context,
  WidgetRef ref, {
  required PlayerState state,
  required Color color,
  double size = 24,
}) {
  if (state.isLoading) {
    return Padding(
      padding: EdgeInsets.all(size * .42),
      child: SizedBox(
        width: size * .72,
        height: size * .72,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          color: color,
        ),
      ),
    );
  }
  return IconButton(
    tooltip: state.isPlaying ? '暂停' : '播放',
    iconSize: size,
    color: color,
    visualDensity: VisualDensity.compact,
    icon: Icon(state.isPlaying ? AppIcons.pause : AppIcons.play),
    onPressed: () =>
        ref.read(playerControllerProvider.notifier).togglePlay(),
  );
}

class _PaperMiniBar extends ConsumerWidget {
  const _PaperMiniBar({
    required this.state,
    required this.progress,
    required this.onOpen,
  });

  final PlayerState state;
  final double progress;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = state.current!;
    final ui = context.musicx;
    return Material(
      color: ui.miniBackground,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 进度条(顶部细线,点击/拖动可跳转)。结构保持与旧版一致:
          // 测试按 FractionallySizedBox 的 GestureDetector 祖先定位它。
          LayoutBuilder(
            builder: (context, constraints) => SizedBox(
              height: 2,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => MiniPlayerBar._seekTo(
                  context,
                  ref,
                  d.localPosition.dx,
                  constraints.maxWidth,
                ),
                onHorizontalDragUpdate: (d) => MiniPlayerBar._seekTo(
                  context,
                  ref,
                  d.localPosition.dx,
                  constraints.maxWidth,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: ui.miniForeground.withValues(alpha: .16),
                    ),
                    FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: progress,
                      child: ColoredBox(color: ui.accent),
                    ),
                  ],
                ),
              ),
            ),
          ),
          InkWell(
            onTap: onOpen,
            child: SizedBox(
              height: 54,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    ArtworkView(
                      url: song.artwork,
                      size: 36,
                      radius: 2,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: ui.miniForeground,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            song.artist ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              color: ui.miniForeground.withValues(alpha: .62),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      MiniPlayerBar._fmt(state.position),
                      style: TextStyle(
                        fontSize: 9,
                        color: ui.miniForeground.withValues(alpha: .62),
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(width: 2),
                    _playPause(
                      context,
                      ref,
                      state: state,
                      color: ui.miniForeground,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeepMiniBar extends ConsumerWidget {
  const _DeepMiniBar({
    required this.state,
    required this.progress,
    required this.onOpen,
  });

  final PlayerState state;
  final double progress;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = state.current!;
    final ui = context.musicx;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            decoration: BoxDecoration(
              color: ui.surface.withValues(alpha: .94),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: ui.line),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .30),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(7, 7, 10, 7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    ClipOval(
                      child: ArtworkView(
                        url: song.artwork,
                        size: 34,
                        radius: 17,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            song.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: ui.text,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            song.artist ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 9, color: ui.muted),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _playPause(
                      context,
                      ref,
                      state: state,
                      color: ui.accent,
                      size: 21,
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 2,
                    backgroundColor: ui.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation(ui.accent),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CreamMiniBar extends ConsumerWidget {
  const _CreamMiniBar({
    required this.state,
    required this.progress,
    required this.onOpen,
  });

  final PlayerState state;
  final double progress;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = state.current!;
    final ui = context.musicx;
    final p = progress.clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            decoration: BoxDecoration(
              color: ui.surface,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFC97F5E).withValues(alpha: .16),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: SweepGradient(
                      colors: [ui.accent, ui.accent, ui.line, ui.line],
                      stops: [0, p, p, 1],
                      transform: const GradientRotation(-math.pi / 2),
                    ),
                  ),
                  padding: const EdgeInsets.all(2.5),
                  child: Container(
                    decoration: BoxDecoration(
                      color: ui.surface,
                      shape: BoxShape.circle,
                    ),
                    padding: const EdgeInsets.all(1.5),
                    child: ClipOval(
                      child: ArtworkView(
                        url: song.artwork,
                        size: 32,
                        radius: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: ui.text,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        '${song.artist ?? ''} · ${MiniPlayerBar._fmt(state.position)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 8, color: ui.muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _playPause(
                  context,
                  ref,
                  state: state,
                  color: ui.accent,
                  size: 21,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
