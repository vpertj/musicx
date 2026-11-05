import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import 'package:musicx/ui/icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musicx/core/download/download_controller.dart';
import 'package:musicx/core/library/library_controller.dart';
import 'package:musicx/core/player/player_controller.dart';
import 'package:musicx/core/settings/desktop_lyrics_settings.dart';
import 'package:musicx/core/tray/tray_service.dart';
import 'package:musicx/core/updater/update_controller.dart';
import 'package:musicx/theme/musicx_style.dart';
import 'package:musicx/ui/desktop_lyrics/desktop_lyrics_service.dart';
import 'package:musicx/ui/downloads/download_page.dart';
import 'package:musicx/ui/library/library_page.dart';
import 'package:musicx/ui/player/player_page.dart';
import 'package:musicx/ui/plugins/plugin_page.dart';
import 'package:musicx/ui/plugins/update_row.dart';
import 'package:musicx/ui/search/search_page.dart';
import 'package:musicx/ui/widgets/app_bottom_nav.dart';
import 'package:musicx/ui/widgets/mini_player_bar.dart';
import 'package:window_manager/window_manager.dart';

/// 应用外壳(桌面优先响应式):
/// - 宽窗口(>=760):左侧导航栏(含歌单列表) + 右侧内容区
/// - 窄窗口:底部导航栏
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  /// 我的页当前显示的歌单(null = 我喜欢的音乐)。
  String? _libraryPlaylistId;

  /// 本次会话是否已弹出过更新提示(避免重复弹窗)。
  bool _updatePromptShown = false;
  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    // 启动后检查更新:发现新版后自动弹窗提示
    Future.microtask(() {
      if (mounted) {
        ref.read(updateControllerProvider.notifier).check();
      }
    });
    _pages = [
      SearchPage(onOpenPlugins: () => _openSettings()),
      LibraryPage(
        key: ValueKey<String?>(_libraryPlaylistId),
        initialPlaylistId: _libraryPlaylistId,
      ),
      const PluginPage(),
    ];
    // 桌面歌词浮窗:定期把当前歌词行推送到独立浮窗(浮窗未开时为空操作)。
    if (DesktopLyricsService.supported) {
      // 浮窗回传:样式改动写回 provider 持久化(主窗口是唯一写者);
      // 「唤出主程序」把主窗口显示并置前。
      DesktopLyricsService.setUpCommandHandler(
        onStyle: (settings) async {
          ref.read(desktopLyricsSettingsProvider.notifier).update(settings);
        },
        onShowMain: () async {
          if (!_wmReady) return;
          try {
            await windowManager.show();
            await windowManager.focus();
            _windowVisible = true;
            await TrayService.instance.refresh();
          } catch (_) {}
        },
      );
      // 先缓存当前样式,浮窗打开时由 service 补推,避免默认样式闪现。
      DesktopLyricsService.pushStyle(ref.read(desktopLyricsSettingsProvider));
      _lyricsTimer = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _pushLyrics(),
      );
    }
    _initTray();
  }

  /// 歌词浮窗开关缓存(托盘菜单勾选态用;真实状态以 service 为准)。
  bool _lyricsOpen = false;

  /// 主窗口可见性缓存(托盘「显示/隐藏」文案用)。
  bool _windowVisible = true;

  /// 系统托盘:菜单动作直接挂到现有 controller / 服务。
  Future<void> _initTray() async {
    if (!TrayService.supported) return;
    // window_manager 的 macOS 插件是「懒初始化」:未先 ensureInitialized 时,
    // 插件内 mainWindow 为 nil,之后任何主窗口 API 都会触发 Swift 强制解包
    // 崩溃(整个进程 Trace/BPT trap 死掉)。主引擎此前从未初始化过它,
    // 于是首次调用(托盘显示/隐藏)直接把应用打死 —— 必须先初始化。
    try {
      await windowManager.ensureInitialized();
      _wmReady = true;
    } catch (_) {
      return; // 初始化失败:完全不碰主窗口 API,避免原生崩溃
    }
    try {
      await TrayService.instance.init(
        state: () {
          final player = ref.read(playerControllerProvider);
          final song = player.current;
          final artist = song?.artist ?? '';
          return TrayStateInput(
            playing: player.isPlaying,
            lyricsOpen: _lyricsOpen,
            windowVisible: _windowVisible,
            songTitle: song == null
                ? null
                : (artist.isEmpty ? song.title : '${song.title} - $artist'),
          );
        },
        actions: TrayActions(
          playPause: () =>
              ref.read(playerControllerProvider.notifier).togglePlay(),
          previous: () =>
              ref.read(playerControllerProvider.notifier).previous(),
          next: () => ref.read(playerControllerProvider.notifier).next(),
          showHide: () async {
            if (!_wmReady) return; // 未初始化时绝不调用原生 API(会崩溃)
            try {
              final visible = await windowManager.isVisible();
              if (visible) {
                _windowVisible = false;
                await windowManager.hide();
              } else {
                await windowManager.show();
                await windowManager.focus();
                _windowVisible = true;
              }
              await TrayService.instance.refresh();
            } catch (_) {}
          },
          toggleLyrics: () async {
            await DesktopLyricsService.toggle();
            _lyricsOpen = await DesktopLyricsService.isOpen();
            await TrayService.instance.refresh();
          },
          quit: () => exit(0),
        ),
      );
      // 回归自检:window_manager 未初始化时调用其 API 会原生崩溃,
      // 该探针断言「初始化后调用是安全的」(MUSICX_TRAY_SELFTEST=1 启用)。
      if (Platform.environment['MUSICX_TRAY_SELFTEST'] == '1') {
        Future.delayed(const Duration(seconds: 3), () async {
          try {
            final visible = await windowManager.isVisible();
            debugPrint('[SELFTEST] window_manager 可用,isVisible=$visible');
          } catch (e) {
            debugPrint('[SELFTEST] window_manager 调用失败: $e');
          }
          Future.delayed(const Duration(seconds: 2), () {
            debugPrint('[SELFTEST] 进程存活:托盘路径未导致崩溃');
          });
        });
      }
    } catch (_) {}
  }

  /// window_manager 主窗口 API 是否可用(未初始化时调用会原生崩溃)。
  bool _wmReady = false;

  Timer? _lyricsTimer;

  /// 推送当前歌词行到桌面歌词浮窗。
  Future<void> _pushLyrics() async {
    try {
      final open = await DesktopLyricsService.isOpen();
      if (_lyricsOpen != open) {
        _lyricsOpen = open;
        await TrayService.instance.refresh();
      }
      if (!open) return;
      final state = ref.read(playerControllerProvider);
      final lines = state.lyric;
      final pos = state.position;
      var idx = -1;
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].time <= pos) {
          idx = i;
        } else {
          break;
        }
      }
      final current = (idx >= 0 && idx < lines.length) ? lines[idx].text : '';
      final next = (idx + 1 < lines.length) ? lines[idx + 1].text : '';
      await DesktopLyricsService.push(
        current: current,
        next: next,
        playing: state.isPlaying,
        hasSong: state.current != null,
        artwork: state.current?.artwork,
      );
    } catch (_) {}
  }

  @override
  void dispose() {
    _lyricsTimer?.cancel();
    super.dispose();
  }

  /// 打开指定歌单(切到我的页并显示该歌单)。
  void _openPlaylist(String id) {
    setState(() {
      _libraryPlaylistId = id;
      _pages[1] = LibraryPage(
        key: ValueKey<String?>(_libraryPlaylistId),
        initialPlaylistId: _libraryPlaylistId,
      );
      _index = 1;
    });
  }

  void _openSettings() {
    setState(() => _index = 2);
  }

  /// 从迷你播放条展开全屏播放器(底部滑入)。
  void _openPlayer() {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 340),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, _, _) => const PlayerPage(overlay: true),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 1),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          );
        },
      ),
    );
  }

  /// 主内容区(不含迷你播放条;迷你条由 build 统一放到最外层以通栏)。
  Widget _content() => IndexedStack(index: _index, children: _pages);

  @override
  Widget build(BuildContext context) {
    // 播放状态变化时同步托盘菜单(播放/暂停文案、歌名)。
    ref.listen(playerControllerProvider, (_, _) {
      TrayService.instance.refresh();
    });
    // 设置改动实时推送到已打开的浮窗。
    ref.listen<DesktopLyricsSettings>(
        desktopLyricsSettingsProvider, (_, next) {
      DesktopLyricsService.pushStyle(next);
    });
    // 监听更新状态:检测到新版本时自动弹窗提示
    ref.listen(updateControllerProvider, (prev, next) {
      if (next.phase == UpdatePhase.ready &&
          next.info != null &&
          next.info!.hasUpdate &&
          !_updatePromptShown) {
        _updatePromptShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) showUpdatePrompt(context, next.info!);
        });
      }
    });

    final isDesktop = MediaQuery.of(context).size.width >= 760;
    final hasSong = ref.watch(playerControllerProvider).current != null;
    final ui = context.musicx;

    if (isDesktop) {
      final sidebar = _Sidebar(
        index: _index,
        onSelect: (i) => setState(() => _index = i),
        onOpenSettings: _openSettings,
        onOpenPlaylist: _openPlaylist,
      );
      // 奶油气泡桌面:播放胶囊只跟在内容区下方(像浮在卡片上),
      // 不像纸墨红/深海那样通栏横跨侧栏。
      if (ui.isCream) {
        return Scaffold(
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                sidebar,
                const VerticalDivider(width: 1),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(child: _content()),
                      if (hasSong) MiniPlayerBar(onOpen: _openPlayer),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    sidebar,
                    const VerticalDivider(width: 1),
                    Expanded(child: _content()),
                  ],
                ),
              ),
              // 迷你播放条通栏:横跨左侧边栏 + 右侧内容区(有歌时)
              if (hasSong) MiniPlayerBar(onOpen: _openPlayer),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          Expanded(child: _content()),
          if (hasSong) MiniPlayerBar(onOpen: _openPlayer),
        ],
      ),
      bottomNavigationBar: AppBottomNav(
        index: _index,
        onSelect: (i) => setState(() => _index = i),
      ),
    );
  }
}

/// 桌面左侧导航栏:导航项 + 我的歌单 + 底部设置。
class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.index,
    required this.onSelect,
    required this.onOpenSettings,
    required this.onOpenPlaylist,
  });

  final int index;
  final ValueChanged<int> onSelect;
  final VoidCallback onOpenSettings;
  final ValueChanged<String> onOpenPlaylist;

  static const _items = [
    (AppIcons.explore, AppIcons.exploreActive, '发现'),
    (AppIcons.libraryOutlined, AppIcons.library, '我的'),
    (AppIcons.settings, AppIcons.settingsActive, '设置'),
  ];

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 6) return '夜深了';
    if (h < 12) return '早上好';
    if (h < 18) return '下午好';
    return '晚上好';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final ui = context.musicx;
    final lib = ref.watch(libraryControllerProvider);
    final downloads = ref.watch(downloadControllerProvider);

    return Container(
      width: 220,
      color: (ui.isPaper || ui.isCream)
          ? ui.background
          : scheme.surfaceContainerLow,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo:纸墨红用宋体黑字,深海用品牌渐变,奶油用头像 + 问候。
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
              child: ui.isCream
                  ? Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: ui.accentGradient,
                            boxShadow: [
                              BoxShadow(
                                color: ui.accent.withValues(alpha: .22),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: const Icon(
                            AppIcons.music,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'MusicX',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: ui.text,
                                ),
                              ),
                              Text(
                                _greeting(),
                                style: TextStyle(
                                  fontSize: 9,
                                  color: ui.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : ui.isPaper
                  ? Text(
                      'MusicX',
                      style: textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: ui.text,
                        letterSpacing: .02,
                      ),
                    )
                  : ShaderMask(
                      shaderCallback: (bounds) =>
                          ui.accentGradient.createShader(bounds),
                      child: Text(
                        'MusicX',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          letterSpacing: -.5,
                        ),
                      ),
                    ),
            ),
            const Divider(height: 1),
            // 导航项
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
              child: Column(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    _NavItem(
                      icon: _items[i].$1,
                      selectedIcon: _items[i].$2,
                      label: _items[i].$3,
                      selected: index == i,
                      onTap: () => onSelect(i),
                    ),
                ],
              ),
            ),
            // 下载音乐
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              child: _NavItem(
                icon: AppIcons.downloaded,
                selectedIcon: AppIcons.downloadedActive,
                label: '下载音乐 (${downloads.length})',
                selected: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const DownloadPage()),
                ),
              ),
            ),
            // 我的歌单
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: [
                  Text(
                    '我的歌单',
                    style: textTheme.labelSmall?.copyWith(
                      color: scheme.outline,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: '新建歌单',
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      AppIcons.add,
                      color: scheme.onSurfaceVariant,
                    ),
                    onPressed: () => _createPlaylist(context, ref),
                  ),
                ],
              ),
            ),
            // 歌单列表
            Expanded(
              child: lib.playlists.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        '还没有歌单\n在歌曲「+」或上方「新建歌单」新建',
                        style: textTheme.labelSmall?.copyWith(
                          color: scheme.outline.withValues(alpha: .8),
                          height: 1.5,
                        ),
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      children: [
                        for (final p in lib.playlists)
                          _PlaylistNavItem(
                            name: p.name,
                            count: p.songs.length,
                            onTap: () => onOpenPlaylist(p.id),
                          ),
                      ],
                    ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _createPlaylist(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('新建歌单'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '歌单名称',
            prefixIcon: Icon(AppIcons.queue),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              ref.read(libraryControllerProvider.notifier).createPlaylist(name);
              Navigator.pop(ctx);
            },
            child: const Text('创建'),
          ),
        ],
      ),
    );
  }
}

/// 侧边栏歌单项。
class _PlaylistNavItem extends StatelessWidget {
  const _PlaylistNavItem({
    required this.name,
    required this.count,
    required this.onTap,
  });

  final String name;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Icon(
                AppIcons.queue,
                size: 17,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                '$count',
                style: Theme.of(
                  context,
                ).textTheme.labelSmall?.copyWith(color: scheme.outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 侧边栏导航项。
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ui = context.musicx;
    final radius = ui.isPaper
        ? 4.0
        : (ui.isCream ? 999.0 : ui.controlRadius);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: selected
            ? ui.accent.withValues(alpha: ui.isDark ? .18 : .12)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(radius),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  size: ui.isPaper ? 20 : 22,
                  color: selected ? ui.accent : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? ui.text : scheme.onSurfaceVariant,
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