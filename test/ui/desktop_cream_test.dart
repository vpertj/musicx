// 奶油气泡桌面版:三列卡片、设置页内联主题卡、播放页常驻队列。
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicx/core/player/player_controller.dart';
import 'package:musicx/core/plugins/plugin_manager.dart';
import 'package:musicx/core/search/recommend.dart';
import 'package:musicx/core/providers.dart';
import 'package:musicx/core/settings/settings_providers.dart';
import 'package:musicx/models/music_item.dart';
import 'package:musicx/theme/musicx_style.dart';
import 'package:musicx/ui/player/player_page.dart';
import 'package:musicx/ui/plugins/plugin_page.dart';
import 'package:musicx/ui/search/search_page.dart';
import 'package:musicx/ui/widgets/song_tile.dart';

class _FakeManager extends PluginManager {
  _FakeManager(super.rootDir);

  @override
  Future<List<Map<String, dynamic>>> topLists({
    String? platform,
    Duration timeout = const Duration(seconds: 15),
  }) async => [
    {'title': '热歌榜', 'id': 'h1', 'platform': 'demo'},
  ];

  @override
  Future<List<Map<String, dynamic>>> topListDetail(
    Map<String, dynamic> topList, {
    Duration timeout = const Duration(seconds: 15),
  }) async => [
    for (var i = 0; i < 6; i++)
      {
        'id': 'r$i',
        'songId': 'r$i',
        'title': '榜单歌曲$i',
        'artist': '歌手$i',
        'platform': 'demo',
        'duration': 180000,
      },
  ];

  @override
  Future<Map<String, dynamic>> search(
    String keyword, {
    int page = 1,
    String? platform,
    Duration timeout = const Duration(seconds: 15),
  }) async => {'isEnd': true, 'data': const []};
}

class _FakePlayer extends PlayerController {
  _FakePlayer(this.songs);

  final List<MusicItem> songs;

  @override
  PlayerState build() => PlayerState(
    queue: songs,
    currentIndex: 0,
    isPlaying: true,
    position: const Duration(seconds: 2),
    duration: const Duration(minutes: 4),
  );
}

MusicItem _song(int i) => MusicItem(
  id: '$i',
  title: '歌曲$i',
  artist: '歌手$i',
  platform: 'demo',
  songId: '$i',
);

void main() {
  late Directory tmp;
  late File settingsFile;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('mx_desktop_cream');
    settingsFile = File('${tmp.path}/settings.json');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  testWidgets('奶油桌面首页:榜单卡片是三列', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pluginManagerProvider.overrideWithValue(_FakeManager(tmp)),
        ],
        child: MaterialApp(
          theme: buildMusicxTheme(MusicxStyle.cream),
          home: Scaffold(
            body: SearchPage(recommendCache: RecommendCache()),
          ),
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 120)),
      );
      await tester.pumpAndSettle();
      if (find.text('榜单歌曲0').evaluate().isNotEmpty) break;
    }

    final grids = tester.widgetList<GridView>(find.byType(GridView));
    final threeCols = grids.any((g) {
      final d = g.gridDelegate;
      return d is SliverGridDelegateWithFixedCrossAxisCount &&
          d.crossAxisCount == 3;
    });
    expect(threeCols, isTrue, reason: '奶油桌面应使用三列卡片');
    // 桌面侧栏已有品牌/问候,内容区不再重复 masthead
    expect(find.text('今天听点什么？'), findsNothing);
  });

  testWidgets('桌面设置页内联三张主题卡(不弹底部面板)', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pluginManagerProvider.overrideWithValue(_FakeManager(tmp)),
            settingsFileProvider.overrideWithValue(settingsFile),
          ],
          child: MaterialApp(
            theme: buildMusicxTheme(MusicxStyle.cream),
            home: const PluginPage(),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 120));
    });
    await tester.pumpAndSettle();

    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();

    // 内联卡片直接可见,不需要先点「主题」行
    expect(find.text('界面主题'), findsOneWidget);
    expect(find.byKey(const ValueKey('theme-option-paper')), findsOneWidget);
    expect(find.byKey(const ValueKey('theme-option-deepSea')), findsOneWidget);
    expect(find.byKey(const ValueKey('theme-option-cream')), findsOneWidget);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(PluginPage)),
    );
    await tester.tap(find.byKey(const ValueKey('theme-option-deepSea')));
    await tester.pumpAndSettle();
    expect(container.read(musicxStyleProvider), MusicxStyle.deepSea);
  });

  testWidgets('超宽播放页:右侧常驻播放队列', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        playerControllerProvider.overrideWith(
          () => _FakePlayer([_song(0), _song(1), _song(2)]),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildMusicxTheme(MusicxStyle.cream),
          home: const PlayerPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('播放队列'), findsOneWidget);
    expect(find.byType(SongTile), findsNWidgets(3));
  });

  testWidgets('普通桌面宽度(900)不显示常驻队列', (tester) async {
    tester.view.physicalSize = const Size(900, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        playerControllerProvider.overrideWith(
          () => _FakePlayer([_song(0), _song(1)]),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: buildMusicxTheme(MusicxStyle.cream),
          home: const PlayerPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('播放队列'), findsNothing);
  });
}
