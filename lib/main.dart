import 'dart:async';
import 'dart:io';

import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musicx/core/settings/settings_providers.dart';
import 'package:musicx/core/updater/apk_installer.dart';
import 'package:musicx/core/utils/app_paths.dart';
import 'package:musicx/theme/musicx_style.dart';
import 'package:musicx/ui/desktop_lyrics/lyrics_window.dart';
import 'ui/home_shell.dart';

/// 升级自愈:记录启动时的版本号,回到前台时若发现应用已被新版本替换
/// (versionCode 变了)就自动重启,避免用户停在旧版本界面。
/// 用户反馈:装完新版本,应用里还是旧版本 —— 根因是旧进程仍在运行。
Future<void> _watchForUpgrade() async {
  if (!Platform.isAndroid) return;
  final atLaunch = await ApkInstaller.versionCode();
  if (atLaunch == null || atLaunch <= 0) return;
  ApkInstaller.listenResume(() async {
    final now = await ApkInstaller.versionCode();
    if (now != null && now != atLaunch) {
      await ApkInstaller.restartApp();
    }
  });
}

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  // 桌面歌词浮窗是独立窗口(独立引擎):先判断当前引擎是否歌词窗口。
  String? windowArguments;
  try {
    final controller = await WindowController.fromCurrentEngine();
    windowArguments = controller.arguments;
  } catch (_) {
    // 非桌面平台或插件不可用:按主窗口处理。
  }
  if (isLyricsWindowArguments(windowArguments)) {
    // 浮窗也要能读 settings.json(首帧样式),先初始化数据目录。
    await AppPaths.init();
    runApp(const ProviderScope(child: LyricsWindow()));
    return;
  }

  // 初始化跨平台数据目录(path_provider)后再启动 UI,
  // 确保各 Controller 读取到正确的数据/插件路径。
  await AppPaths.init();
  unawaited(_watchForUpgrade());

  // 后台播放:注册前台媒体服务(通知栏 + 锁屏控制,息屏继续播)。
  // 这是「息屏就停」的根因修复:此前播放全程跑在普通应用进程里,没有前台服务,
  // 息屏后系统把进程当缓存进程冻结/回收,播放随即停止。
  if (Platform.isAndroid || Platform.isIOS) {
    await JustAudioBackground.init(
      androidNotificationChannelId: 'com.musicx.musicx.channel.audio',
      androidNotificationChannelName: 'MusicX 播放',
      androidNotificationOngoing: true,
    );
  }

  runApp(const ProviderScope(child: MusicxApp()));
  unawaited(_requestNotificationPermission());
}

/// Android 13+ 需要通知权限才会显示媒体通知(前台服务与播放不受影响);
/// 用户在系统弹窗里拒绝也不影响继续播放。
Future<void> _requestNotificationPermission() async {
  if (!Platform.isAndroid) return;
  try {
    await const MethodChannel(
      'musicx/installer',
    ).invokeMethod('requestNotificationPermission');
  } catch (_) {
    // 老系统或渠道不可用:忽略
  }
}

class MusicxApp extends ConsumerWidget {
  const MusicxApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 三套界面主题各自带固定明暗(纸墨红/奶油浅色,深海深色),
    // 因此不再叠加旧的 light/dark 开关。
    final style = ref.watch(musicxStyleProvider);
    final theme = buildMusicxTheme(style);
    final dark = theme.brightness == Brightness.dark;
    // 系统状态栏/导航栏跟随主题:深海是深色底,若沿用浅色系统栏会割裂。
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: theme.scaffoldBackgroundColor,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: MaterialApp(
        title: 'MusicX',
        debugShowCheckedModeBanner: false,
        theme: theme,
        darkTheme: theme,
        themeMode: ThemeMode.light,
        home: const HomeShell(),
      ),
    );
  }
}