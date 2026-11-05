import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:musicx/ui/icons.dart';
import 'package:musicx/ui/tokens.dart';
import 'package:musicx/core/download/download_controller.dart';
import 'package:musicx/core/library/library_controller.dart';
import 'package:musicx/ui/widgets/download_picker.dart';
import 'package:musicx/ui/widgets/playlist_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musicx/core/player/player_controller.dart';
import 'package:musicx/core/utils/format.dart';
import 'package:musicx/models/lyric_line.dart';
import 'package:musicx/models/music_item.dart';
import 'package:musicx/theme/musicx_style.dart';
import 'package:musicx/ui/desktop_lyrics/desktop_lyrics_service.dart';
import 'package:musicx/ui/widgets/artwork_view.dart';
import 'package:musicx/ui/widgets/seek_bar.dart';
import 'package:musicx/ui/widgets/song_tile.dart';

/// 全屏播放器。
/// [overlay] 为 true 时表示从迷你播放条以路由形式进入,顶部显示收起按钮。
class PlayerPage extends ConsumerWidget {
  const PlayerPage({super.key, this.overlay = false});

  final bool overlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerControllerProvider);
    final ctrl = ref.read(playerControllerProvider.notifier);
    final song = state.current;

    return Scaffold(
      extendBody: true,
      body: _PlayerBackdrop(
        child: SafeArea(
          child: song == null
              ? _EmptyPlayer(overlay: overlay)
              : _PlayerBody(state: state, ctrl: ctrl, overlay: overlay),
        ),
      ),
    );
  }
}

class _PlayerBody extends StatefulWidget {
  const _PlayerBody({
    required this.state,
    required this.ctrl,
    required this.overlay,
  });

  final PlayerState state;
  final PlayerController ctrl;
  final bool overlay;

  @override
  State<_PlayerBody> createState() => _PlayerBodyState();
}

class _PlayerBodyState extends State<_PlayerBody> {
  bool _showLyric = false;

  @override
  Widget build(BuildContext context) {
    final song = widget.state.current!;
    final ui = context.musicx;
    final progress = widget.state.duration.inMilliseconds > 0
        ? (widget.state.position.inMilliseconds /
                  widget.state.duration.inMilliseconds)
              .clamp(0.0, 1.0)
        : 0.0;

    return Column(
      children: [
        _TopBar(
          overlay: widget.overlay,
          queueCount: widget.state.queue.length,
          onShowQueue: () => _showQueue(context),
          onToggleLyrics: () => DesktopLyricsService.toggle(),
        ),
        // 唱片 / 歌词 切换
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ViewToggle(
                icon: AppIcons.album,
                label: '唱片',
                selected: !_showLyric,
                onTap: () => setState(() => _showLyric = false),
              ),
              const SizedBox(width: 8),
              _ViewToggle(
                icon: AppIcons.lyricsActive,
                label: '歌词',
                selected: _showLyric,
                onTap: () => setState(() => _showLyric = true),
              ),
            ],
          ),
        ),
        // 内容区:唱片 / 歌词(均不含进度条与控制,由底部固定控制台提供)
        // 桌面宽屏(>=760)左右分栏:左唱片、右信息;窄屏保持居中纵向
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 760;
              // 超宽桌面:右侧常驻播放队列(不必每次点开弹层)。
              final showQueueRail = constraints.maxWidth >= 980;
              final Widget main;
              if (_showLyric) {
                main = _LyricView(
                  lyric: widget.state.lyric,
                  position: widget.state.position,
                );
              } else if (wide) {
                main = Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: _Artwork(
                            song: song,
                            playing: widget.state.isPlaying,
                            progress: progress,
                          ),
                        ),
                      ),
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(
                      flex: 4,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(36, 16, 36, 8),
                            child: _SongInfo(
                              song: song,
                              error: widget.state.error,
                            ),
                          ),
                          // 宽屏唱片视图右侧同时显示滚动歌词
                          Expanded(
                            child: _LyricView(
                              lyric: widget.state.lyric,
                              position: widget.state.position,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              } else {
                main = SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 8),
                      _Artwork(
                        song: song,
                        playing: widget.state.isPlaying,
                        progress: progress,
                        compact: true,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 36),
                        child: _SongInfo(
                          song: song,
                          error: widget.state.error,
                        ),
                      ),
                      // 唱片视图下方原本是一大片空白:放 5 行滚动歌词,
                      // 听歌时不切到「歌词」页也能看到当前句(用户诉求)。
                      const SizedBox(height: 18),
                      SizedBox(
                        height: 150,
                        child: ui.isCream
                            ? Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: ui.surface.withValues(alpha: .82),
                                  borderRadius: BorderRadius.circular(18),
                                ),
                                child: _LyricWindow(
                                  lyric: widget.state.lyric,
                                  position: widget.state.position,
                                ),
                              )
                            : _LyricWindow(
                                lyric: widget.state.lyric,
                                position: widget.state.position,
                              ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                );
              }
              if (!showQueueRail) return main;
              return Row(
                children: [
                  Expanded(child: main),
                  const _QueueRail(),
                ],
              );
            },
          ),
        ),
        // 底部固定控制台:进度条 + 时间 + 控制按钮,两种视图共用
        _BottomConsole(state: widget.state, ctrl: widget.ctrl),
      ],
    );
  }

  static void _showQueue(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _QueueSheet(),
    );
  }
}

/// 唱片 / 歌词 视图切换按钮。
class _ViewToggle extends StatelessWidget {
  const _ViewToggle({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ui = context.musicx;
    final radius = ui.isPaper ? 3.0 : ui.controlRadius;
    return Material(
      color: selected ? scheme.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: AppSize.iconSmall,
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpacing.xs + 1),
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 底部固定控制台:进度条 + 时间 + 控制按钮。
/// 唱片 / 歌词视图共用,始终可见,避免歌词模式下无法控制播放。
/// 播放队列入口已移至顶部栏右上角(_TopBar)。
class _BottomConsole extends StatelessWidget {
  const _BottomConsole({required this.state, required this.ctrl});

  final PlayerState state;
  final PlayerController ctrl;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ui = context.musicx;
    final isDark = scheme.brightness == Brightness.dark;

    return Container(
      decoration: ui.isPaper
          ? BoxDecoration(
              color: ui.background,
              border: Border(top: BorderSide(color: ui.line)),
            )
          : ui.isCream
          ? BoxDecoration(
              color: ui.surface.withValues(alpha: .64),
              border: Border(
                top: BorderSide(color: ui.line.withValues(alpha: .7)),
              ),
            )
          : BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  (isDark ? Colors.black : scheme.surface).withValues(
                    alpha: .35,
                  ),
                ],
              ),
            ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 6, 24, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 进度条上方的操作条:左侧下载当前播放的这首歌(用户诉求),
              // 右侧是播放中同样高频的收藏与加入歌单。
              _NowPlayingActions(song: state.current),
              // 进度条 + 时间
              SeekBar(
                position: state.position,
                duration: state.duration,
                onSeekEnd: ctrl.seek,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _TimeText(formatDuration(state.position)),
                    _TimeText(formatDuration(state.duration)),
                  ],
                ),
              ),
              const SizedBox(height: 2),
              _Controls(state: state, ctrl: ctrl),
            ],
          ),
        ),
      ),
    );
  }
}

/// 唱片视图下方的紧凑歌词窗口:固定 5 行,当前句居中高亮。
///
/// 与 [_LyricView](整页滚动)分开:这里不做滚动,当前句恒定在第 3 行,
/// 因此不会随进度跳动;行高固定,避免歌词长度不同导致布局抖动。
class _LyricWindow extends StatelessWidget {
  const _LyricWindow({
    required this.lyric,
    required this.position,
  });

  final List<LyricLine> lyric;
  final Duration position;

  /// 固定展示 5 行(当前句居中)。
  static const int visibleLines = 5;

  /// 当前句下标(最后一条时间 <= 当前进度的行);前奏阶段为 -1。
  int get _currentIndex {
    var idx = -1;
    for (var i = 0; i < lyric.length; i++) {
      if (lyric[i].time <= position) {
        idx = i;
      } else {
        break;
      }
    }
    return idx;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    if (lyric.isEmpty) {
      return Center(
        child: Text(
          '暂无歌词',
          style: textTheme.bodySmall?.copyWith(color: scheme.outline),
        ),
      );
    }

    final idx = _currentIndex;
    final center = visibleLines ~/ 2;
    const lineHeight = 30.0;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var slot = 0; slot < visibleLines; slot++)
          SizedBox(
            height: lineHeight,
            child: _slot(context, idx + slot - center, idx),
          ),
      ],
    );
  }

  Widget _slot(BuildContext context, int lineIndex, int currentIndex) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final ui = context.musicx;
    // 超出范围:留空占位,保证当前句位置恒定(不跳动)
    if (lineIndex < 0 || lineIndex >= lyric.length) {
      return const SizedBox.shrink();
    }
    final current = lineIndex == currentIndex;
    final activeColor = ui.isPaper ? ui.accent2 : ui.accent;
    return AnimatedDefaultTextStyle(
      duration: const Duration(milliseconds: 200),
      style: textTheme.bodyMedium!.copyWith(
        fontFamily: ui.isPaper ? ui.displayFontFamily : null,
        fontSize: current ? 16 : 13,
        fontWeight: current ? FontWeight.w700 : FontWeight.w400,
        color: current ? activeColor : scheme.onSurfaceVariant,
        height: 1.3,
      ),
      child: Center(
        child: Text(
          lyric[lineIndex].text,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// 歌词视图:滚动高亮当前行。
class _LyricView extends StatefulWidget {
  const _LyricView({required this.lyric, required this.position});

  final List<LyricLine> lyric;
  final Duration position;

  @override
  State<_LyricView> createState() => _LyricViewState();
}

class _LyricViewState extends State<_LyricView> {
  final ScrollController _scroll = ScrollController();

  /// 上一次高亮的歌词行,用于仅在行切换时滚动(避免每次进度更新都触发动画)。
  int _lastIndex = -1;

  int get _currentIndex {
    var idx = -1;
    for (var i = 0; i < widget.lyric.length; i++) {
      if (widget.lyric[i].time <= widget.position) {
        idx = i;
      } else {
        break;
      }
    }
    return idx;
  }

  @override
  void didUpdateWidget(covariant _LyricView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final idx = _currentIndex;
    if (idx == _lastIndex) return;
    _lastIndex = idx;
    if (idx >= 0 && _scroll.hasClients) {
      // 估算行高:普通行 15px 字体 + 上下 padding 16 ≈ 40;高亮行稍高
      // 目标:当前行尽量位于可视区中部(近似),保留上下留白
      const lineHeight = 44.0;
      final viewport = _scroll.position.viewportDimension;
      final target = (idx * lineHeight) - (viewport / 2) + lineHeight / 2;
      _scroll.animateTo(
        target < 0 ? 0 : target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (widget.lyric.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(AppIcons.lyrics, size: AppSize.iconEmpty, color: scheme.outline),
            const SizedBox(height: 14),
            Text(
              '暂无歌词',
              style: textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }
    final idx = _currentIndex;
    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.symmetric(vertical: 100),
      itemCount: widget.lyric.length,
      itemBuilder: (context, i) {
        final current = i == idx;
        return AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 200),
          style: textTheme.bodyLarge!.copyWith(
            fontSize: current ? 18 : 15,
            fontWeight: current ? FontWeight.w700 : FontWeight.w400,
            color: current ? scheme.primary : scheme.onSurfaceVariant,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 40),
            child: Text(
              widget.lyric[i].text,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }
}

/// 顶部栏:overlay 模式显示收起按钮,标题“正在播放”居中;右上角为播放队列入口。
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.overlay,
    required this.queueCount,
    required this.onShowQueue,
    required this.onToggleLyrics,
  });

  final bool overlay;
  final int queueCount;
  final VoidCallback onShowQueue;
  final VoidCallback onToggleLyrics;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final title = Text(
      '正在播放',
      style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    );

    // 右上角:播放队列入口(带数量徽标)
    final queueButton = IconButton(
      tooltip: '播放队列 ($queueCount)',
      iconSize: 26,
      icon: Badge(
        isLabelVisible: queueCount > 0,
        label: Text('$queueCount'),
        child: const Icon(AppIcons.queue),
      ),
      onPressed: onShowQueue,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: SizedBox(
        height: 48,
        child: Stack(
          children: [
            if (overlay)
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  tooltip: '收起',
                  iconSize: 30,
                  icon: const Icon(AppIcons.chevronDown),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              )
            else
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: title,
                ),
              ),
            // overlay 模式标题居中;非 overlay 标题已在左侧,此处不重复
            if (overlay) Center(child: title),
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 桌面歌词:仅桌面平台显示
                  if (DesktopLyricsService.supported)
                    IconButton(
                      tooltip: '桌面歌词',
                      iconSize: 24,
                      icon: const Icon(AppIcons.subtitles),
                      onPressed: onToggleLyrics,
                    ),
                  queueButton,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 歌曲信息区:标题 + 歌手/专辑 + 播放错误提示。
/// 桌面分栏与窄屏纵向布局共用。
class _SongInfo extends StatelessWidget {
  const _SongInfo({required this.song, this.error});

  final MusicItem song;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final ui = context.musicx;
    final isWide = MediaQuery.sizeOf(context).width >= 760;
    final titleStyle = ui.isPaper
        ? textTheme.headlineSmall?.copyWith(
            fontSize: 25,
            fontWeight: FontWeight.w600,
            height: 1.2,
            color: ui.text,
          )
        : ui.isCream
        ? textTheme.titleLarge?.copyWith(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            height: 1.25,
            color: ui.text,
          )
        : textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.25,
          );

    return Column(
      crossAxisAlignment: isWide
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          song.title,
          textAlign: isWide ? TextAlign.left : TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        ),
        const SizedBox(height: 8),
        Text(
          [
            song.artist,
            song.album,
          ].whereType<String>().where((s) => s.isNotEmpty).join(' · '),
          textAlign: isWide ? TextAlign.left : TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
        if (error != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: scheme.error.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '播放失败:$error',
              textAlign: isWide ? TextAlign.left : TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: scheme.error),
            ),
          ),
        ],
      ],
    );
  }
}

/// 网易云式旋转唱片:圆形封面 + 播放旋转 / 暂停停转 + 背景光晕。
class _Artwork extends StatefulWidget {
  const _Artwork({
    required this.song,
    required this.playing,
    this.compact = false,
    this.progress = 0,
  });

  final MusicItem song;
  final bool playing;

  /// 紧凑模式:缩小唱片尺寸,适配矮窗口。
  final bool compact;

  /// 当前播放进度 0~1(奶油主题的唱片进度环用)。
  final double progress;

  @override
  State<_Artwork> createState() => _ArtworkState();
}

class _ArtworkState extends State<_Artwork>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    );
    if (widget.playing) _spin.repeat();
  }

  @override
  void didUpdateWidget(covariant _Artwork oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_spin.isAnimating) {
      _spin.repeat();
    } else if (!widget.playing && _spin.isAnimating) {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ui = context.musicx;
    if (ui.isPaper) {
      final box = widget.compact ? 200.0 : 230.0;
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: box,
          height: box,
          decoration: BoxDecoration(
            color: ui.surfaceAlt,
            border: Border.all(color: ui.text, width: 1),
          ),
          child: Center(
            child: RotationTransition(
              turns: _spin,
              child: _PaperVinyl(
                song: widget.song,
                size: box * .58,
              ),
            ),
          ),
        ),
      );
    }
    if (ui.isCream) {
      final size = widget.compact ? 208.0 : 236.0;
      final p = widget.progress.clamp(0.0, 1.0);
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: SweepGradient(
              colors: [ui.accent, ui.accent, ui.line, ui.line],
              stops: [0, p, p, 1],
              transform: const GradientRotation(-math.pi / 2),
            ),
            boxShadow: [
              BoxShadow(
                color: ui.accent.withValues(alpha: .18),
                blurRadius: 36,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ui.surface,
            ),
            padding: const EdgeInsets.all(6),
            child: ClipOval(
              child: ArtworkView(
                url: widget.song.artwork,
                size: size - 24,
                radius: 0,
              ),
            ),
          ),
        ),
      );
    }
    final box = widget.compact ? 240.0 : 300.0;
    final halo = widget.compact ? 280.0 : 360.0;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: box,
        height: box,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // 背景光晕(主题色,低饱和)
            Container(
              width: halo,
              height: halo,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    scheme.primary.withValues(alpha: .40),
                    scheme.primary.withValues(alpha: .14),
                    Colors.transparent,
                  ],
                  stops: const [0, .55, 1],
                ),
              ),
            ),
            // 旋转唱片
            RotationTransition(
              turns: _spin,
              child: _Disc(song: widget.song, size: widget.compact ? 230 : 280),
            ),
          ],
        ),
      ),
    );
  }
}

/// 纸墨红:方形画框内的黑胶(中心是朱砂标签)。
class _PaperVinyl extends StatelessWidget {
  const _PaperVinyl({required this.song, required this.size});

  final MusicItem song;
  final double size;

  @override
  Widget build(BuildContext context) {
    final ui = context.musicx;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            ui.accent,
            ui.accent,
            const Color(0xFF2A2621),
            const Color(0xFF1D1A16),
          ],
          stops: const [0, .34, .36, 1],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ui.background,
          ),
        ),
      ),
    );
  }
}

/// 唱片本体:圆形封面 + CD 外圈 + 轴心孔。
class _Disc extends StatelessWidget {
  const _Disc({required this.song, this.size = 280});

  final MusicItem song;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .45),
            blurRadius: 40,
            offset: const Offset(0, 16),
          ),
        ],
      ),
      child: ClipOval(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ArtworkView(url: song.artwork, size: size, radius: 0),
            // CD 外圈高光环
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: .18),
                  width: 6,
                ),
              ),
            ),
            // 唱片内圈细环
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.black.withValues(alpha: .25),
                  width: 28,
                ),
              ),
            ),
            // 轴心孔(播放时高亮)
            Center(
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: .5),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Center(
                  child: Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      // 遗留紫灰 #3E3557 → 主题中性色(全 App 黑白灰 + 品牌红)
                      color: scheme.onSurfaceVariant.withValues(alpha: .55),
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

/// 控制区:随机 / 上一首 / 播放暂停 / 下一首 / 循环。
class _Controls extends StatelessWidget {
  const _Controls({required this.state, required this.ctrl});

  final PlayerState state;
  final PlayerController ctrl;

  @override
  Widget build(BuildContext context) {
    final canPrev =
        state.currentIndex > 0 ||
        state.repeatMode != LoopMode.off ||
        state.shuffle;
    final canNext =
        state.currentIndex < state.queue.length - 1 ||
        state.repeatMode != LoopMode.off ||
        state.shuffle;
    final repeatLabel = switch (state.repeatMode) {
      LoopMode.off => '顺序播放',
      LoopMode.all => '列表循环',
      LoopMode.one => '单曲循环',
    };
    final repeatIcon = switch (state.repeatMode) {
      LoopMode.one => AppIcons.repeatOne,
      _ => AppIcons.repeat,
    };

    // 窄屏(<380)使用紧凑间距与按钮,避免溢出
    final compact = MediaQuery.sizeOf(context).width < 380;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _RoundToggle(
            tooltip: '随机播放',
            icon: AppIcons.shuffle,
            active: state.shuffle,
            onPressed: ctrl.toggleShuffle,
          ),
          SizedBox(width: compact ? 10 : 18),
          IconButton(
            tooltip: '上一首',
            iconSize: compact ? 36 : 42,
            icon: const Icon(AppIcons.prev),
            onPressed: canPrev ? ctrl.previous : null,
          ),
          SizedBox(width: compact ? 6 : 12),
          _PlayButton(
            playing: state.isPlaying,
            onPressed: ctrl.togglePlay,
            compact: compact,
          ),
          SizedBox(width: compact ? 6 : 12),
          IconButton(
            tooltip: '下一首',
            iconSize: compact ? 36 : 42,
            icon: const Icon(AppIcons.next),
            onPressed: canNext ? ctrl.next : null,
          ),
          SizedBox(width: compact ? 10 : 18),
          _RoundToggle(
            tooltip: repeatLabel,
            icon: repeatIcon,
            active: state.repeatMode != LoopMode.off,
            onPressed: ctrl.toggleRepeat,
          ),
        ],
      ),
    );
  }
}

class _RoundToggle extends StatelessWidget {
  const _RoundToggle({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      icon: Icon(
        icon,
        size: 22,
        color: active ? scheme.primary : scheme.onSurfaceVariant,
      ),
      onPressed: onPressed,
    );
  }
}

/// 大号渐变播放 / 暂停键。
class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.playing,
    required this.onPressed,
    this.compact = false,
  });

  final bool playing;
  final VoidCallback onPressed;

  /// 窄屏紧凑模式:缩小按钮尺寸。
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ui = context.musicx;
    final bg = ui.isPaper ? ui.text : scheme.primary;
    final fg = ui.isPaper ? ui.background : scheme.onPrimary;
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: ui.isPaper
            ? null
            : [
                BoxShadow(
                  color: bg.withValues(alpha: .45),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: Ink(
          width: compact ? 62 : 72,
          height: compact ? 62 : 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: Icon(
              playing ? AppIcons.pause : AppIcons.play,
              size: compact ? 34 : 40,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

class _TimeText extends StatelessWidget {
  const _TimeText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: AppText.rowSubtitle,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

/// 播放队列底部弹层:跟随播放状态实时高亮当前曲目。
/// 播放页进度条上方的操作条:下载 / 收藏 / 加入歌单。
class _NowPlayingActions extends ConsumerWidget {
  const _NowPlayingActions({required this.song});

  final MusicItem? song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = song;
    if (s == null) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final downloaded = ref
        .watch(downloadControllerProvider)
        .any((d) => d.song.id == s.id && d.song.platform == s.platform);
    final isFav = ref
        .watch(libraryControllerProvider)
        .favorites
        .any((f) => f.id == s.id && f.platform == s.platform);

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          // 下载:已下载时显示勾选态,避免重复下载
          TextButton.icon(
            onPressed: downloaded
                ? () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('这首歌已下载')),
                  )
                : () => showDownloadPicker(context, ref, s),
            icon: Icon(
              downloaded
                  ? AppIcons.checkCircle
                  : AppIcons.download,
              size: 18,
            ),
            label: Text(downloaded ? '已下载' : '下载'),
            style: TextButton.styleFrom(
              foregroundColor: scheme.onSurfaceVariant,
              textStyle: textTheme.labelMedium,
            ),
          ),
          const Spacer(),
          IconButton(
            tooltip: isFav ? '取消喜欢' : '喜欢',
            iconSize: 20,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              isFav ? AppIcons.favoriteActive : AppIcons.favorite,
              color: isFav ? scheme.primary : scheme.onSurfaceVariant,
            ),
            onPressed: () =>
                ref.read(libraryControllerProvider.notifier).toggleFavorite(s),
          ),
          IconButton(
            tooltip: '加入歌单',
            iconSize: 20,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              AppIcons.addToPlaylist,
              color: scheme.onSurfaceVariant,
            ),
            onPressed: () => showPlaylistPicker(context, ref, s),
          ),
        ],
      ),
    );
  }
}

/// 桌面超宽布局的常驻播放队列:省掉「点右上角打开底部弹层」这一步。
class _QueueRail extends ConsumerWidget {
  const _QueueRail();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerControllerProvider);
    final ui = context.musicx;
    final textTheme = Theme.of(context).textTheme;
    // 用 Material 承载队列行:ListTile 的点击水波纹画在最近的 Material 上;
    // 若直接给 Container 上背景色,水波纹会被盖住(Flutter 会报断言)。
    return SizedBox(
      width: 264,
      child: Material(
        color: ui.surface,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: ui.line)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
                child: Row(
                  children: [
                    Text(
                      '播放队列',
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${state.queue.length} 首',
                      style: TextStyle(fontSize: 9, color: ui.muted),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: state.queue.isEmpty
                    ? Center(
                        child: Text(
                          '队列为空',
                          style: TextStyle(fontSize: 11, color: ui.muted),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        itemCount: state.queue.length,
                        itemBuilder: (context, i) {
                          final song = state.queue[i];
                          return SongTile(
                            song: song,
                            dense: true,
                            highlighted: i == state.currentIndex,
                            onTap: () => ref
                                .read(playerControllerProvider.notifier)
                                .playAt(i),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueSheet extends ConsumerWidget {
  const _QueueSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playerControllerProvider);
    final ctrl = ref.read(playerControllerProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 12),
            child: Row(
              children: [
                Text(
                  '播放队列',
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  '${state.queue.length} 首',
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: state.queue.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        '队列为空,去搜索页添加歌曲吧',
                        style: textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: state.queue.length,
                    itemBuilder: (context, i) {
                      final s = state.queue[i];
                      final isCurrent = i == state.currentIndex;
                      final queuedDownloaded = ref
                          .watch(downloadControllerProvider)
                          .any(
                            (d) =>
                                d.song.id == s.id && d.song.platform == s.platform,
                          );
                      return SongTile(
                        song: s,
                        highlighted: isCurrent,
                        onTap: () => ctrl.playAt(i),
                        // 在队列里切歌时想下载同一首很自然(用户诉求)
                        onDownload: queuedDownloaded
                            ? null
                            : () => showDownloadPicker(context, ref, s),
                        trailing: isCurrent
                            ? Icon(
                                AppIcons.volume,
                                size: 20,
                                color: scheme.primary,
                              )
                            : null,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// 空态:尚未播放任何歌曲。
class _EmptyPlayer extends StatelessWidget {
  const _EmptyPlayer({required this.overlay});

  final bool overlay;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        if (overlay)
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: '收起',
              iconSize: 30,
              icon: const Icon(AppIcons.chevronDown),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        scheme.primary.withValues(alpha: .45),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Icon(
                    AppIcons.music,
                    size: 48,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  '暂无播放内容',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '去搜索页发现好音乐吧',
                  style: textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 播放页背景:三套主题各自的底色/氛围。
///
/// - 纸墨红:纯纸色(编辑式,不加装饰);
/// - 深海电台:深海底色 + 两团青/紫光晕;
/// - 奶油气泡:奶油到蜜桃的竖向渐变。
class _PlayerBackdrop extends StatelessWidget {
  const _PlayerBackdrop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ui = context.musicx;
    if (ui.isPaper) {
      return Container(color: ui.background, child: child);
    }
    if (ui.isCream) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF4E8), Color(0xFFFFE9E1)],
          ),
        ),
        child: child,
      );
    }
    return Container(
      color: ui.background,
      child: Stack(
        children: [
          Positioned(
            left: -60,
            top: 60,
            child: _glow(240, ui.accent, .30),
          ),
          Positioned(
            right: -80,
            bottom: 120,
            child: _glow(280, ui.accent2, .26),
          ),
          Positioned.fill(child: child),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color, double alpha) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}
