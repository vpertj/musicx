import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicx/core/settings/settings_providers.dart';
import 'package:musicx/theme/musicx_style.dart';

void main() {
  late Directory tmp;
  late File file;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('mx_theme');
    file = File('${tmp.path}/settings.json');
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  /// 用独立临时设置文件构造容器,避免测试间共享持久化状态、不污染真实配置。
  ProviderContainer makeContainer() => ProviderContainer(
        overrides: [
          settingsFileProvider.overrideWithValue(
            File('${tmp.path}/settings.json'),
          ),
        ],
      );

  test('默认纸墨红', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    expect(c.read(musicxStyleProvider), MusicxStyle.paper);
  });

  test('选深海电台并持久化(重启后保持)', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(musicxStyleProvider.notifier).select(MusicxStyle.deepSea);
    expect(c.read(musicxStyleProvider), MusicxStyle.deepSea);

    final c2 = makeContainer();
    addTearDown(c2.dispose);
    expect(c2.read(musicxStyleProvider), MusicxStyle.deepSea);
  });

  test('选奶油气泡并可切回纸墨红', () {
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(musicxStyleProvider.notifier).select(MusicxStyle.cream);
    expect(c.read(musicxStyleProvider), MusicxStyle.cream);

    c.read(musicxStyleProvider.notifier).select(MusicxStyle.paper);
    expect(c.read(musicxStyleProvider), MusicxStyle.paper);

    final c2 = makeContainer();
    addTearDown(c2.dispose);
    expect(c2.read(musicxStyleProvider), MusicxStyle.paper);
  });

  test('未知主题值回落纸墨红', () {
    file.writeAsStringSync(jsonEncode({'uiStyle': 'neon-unknown'}));
    final c = makeContainer();
    addTearDown(c.dispose);
    expect(c.read(musicxStyleProvider), MusicxStyle.paper);
  });

  test('切主题不冲掉其它设置项(desktopLyrics 保留)', () {
    file.writeAsStringSync(
      jsonEncode({'desktopLyrics': {'fontSize': 44}}),
    );
    final c = makeContainer();
    addTearDown(c.dispose);
    c.read(musicxStyleProvider.notifier).select(MusicxStyle.deepSea);

    final map =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    expect(map['uiStyle'], 'deepSea');
    expect((map['desktopLyrics'] as Map)['fontSize'], 44);
  });
}
