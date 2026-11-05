import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicx/core/plugins/plugin_manager.dart';
import 'package:musicx/core/search/search_controller.dart'
    show pluginManagerProvider;
import 'package:musicx/core/settings/settings_providers.dart';
import 'package:musicx/theme/musicx_style.dart';
import 'package:musicx/ui/plugins/plugin_page.dart';

const _demoPlugin = '''
module.exports = { platform: "demo", version: "0.1.0",
  search: function(q){ return Promise.resolve({isEnd:true,data:[{id:"1",title:"测试歌",artist:"歌手",songId:"1"}]}); },
  getMediaSource: function(m){ return Promise.resolve({url:"https://example.com/test.mp3"}); }
};
''';

void main() {
  late Directory tmp;
  late File settingsFile;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('musicx_appear');
    File('${tmp.path}/demo.js').writeAsStringSync(_demoPlugin);
    settingsFile = File('${tmp.path}/settings.json');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  Future<(ProviderContainer, WidgetTester)> pumpPage(
    WidgetTester tester,
  ) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            pluginManagerProvider.overrideWithValue(PluginManager(tmp)),
            settingsFileProvider.overrideWithValue(settingsFile),
          ],
          child: const MaterialApp(home: PluginPage()),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(PluginPage)),
    );
    return (container, tester);
  }

  testWidgets('设置页可选三套界面主题并持久化', (tester) async {
    final (container, _) = await pumpPage(tester);

    // 默认纸墨红
    expect(container.read(musicxStyleProvider), MusicxStyle.paper);

    // 左侧「外观」→ 主题行(显示当前主题名)
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('settings-row-主题')), findsOneWidget);
    expect(find.text('纸墨红'), findsOneWidget);

    // 打开选择面板,三个选项齐全
    await tester.tap(find.byKey(const ValueKey('settings-row-主题')));
    await tester.pumpAndSettle();
    expect(find.text('界面主题'), findsOneWidget);
    expect(find.byKey(const ValueKey('theme-option-paper')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('theme-option-deepSea')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('theme-option-cream')), findsOneWidget);

    // 选深海电台:立即生效 + 落盘
    await tester.tap(find.byKey(const ValueKey('theme-option-deepSea')));
    await tester.pumpAndSettle();
    expect(container.read(musicxStyleProvider), MusicxStyle.deepSea);
    final saved =
        jsonDecode(settingsFile.readAsStringSync()) as Map<String, dynamic>;
    expect(saved['uiStyle'], 'deepSea');

    // 再选奶油气泡
    await tester.tap(find.byKey(const ValueKey('theme-option-cream')));
    await tester.pumpAndSettle();
    expect(container.read(musicxStyleProvider), MusicxStyle.cream);
    final saved2 =
        jsonDecode(settingsFile.readAsStringSync()) as Map<String, dynamic>;
    expect(saved2['uiStyle'], 'cream');
  });

  testWidgets('已保存的主题在重启后显示在设置行', (tester) async {
    settingsFile.writeAsStringSync(jsonEncode({'uiStyle': 'deepSea'}));
    final (container, _) = await pumpPage(tester);
    expect(container.read(musicxStyleProvider), MusicxStyle.deepSea);

    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    expect(find.text('深海电台'), findsOneWidget);
  });
}
