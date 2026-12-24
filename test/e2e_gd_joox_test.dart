// GD Music (joox) plugin e2e: genuine-first search, playable URL, lyric.
@Tags(['network'])
library;

// e2e diagnostics use print intentionally.
// ignore_for_file: avoid_print

import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:musicx/core/plugins/plugin_manager.dart';
import 'package:musicx/core/plugins/auto_source_order.dart' show kGdJooxPlatform;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = null;

  test('e2e: GD joox search + playable full-song URL + lyric', () async {
    final tmp = Directory.systemTemp.createTempSync('musicx_gdjoox');
    addTearDown(() => tmp.deleteSync(recursive: true));
    File('${tmp.path}/gd_joox.js')
        .writeAsStringSync(File('assets/plugins/gd_joox.js').readAsStringSync());

    final manager = PluginManager(tmp);
    final result = await manager.search(
      '晴天 周杰伦',
      platform: kGdJooxPlatform,
      timeout: const Duration(seconds: 20),
    );
    final data = (result['data'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    expect(data, isNotEmpty, reason: 'GD joox search should return songs');
    print('GD search #1: ${data.first['title']} | ${data.first['artist']}');

    // Top hit must be the genuine track (joox uses traditional Chinese).
    expect('${data.first['title']}'.contains('晴天'), isTrue);
    expect('${data.first['artist']}'.contains('周杰'), isTrue,
        reason: 'joox 正主应为 周杰倫');

    final song = Map<String, dynamic>.from(data.first);
    final media = await manager.resolveMediaSource(song);
    final url = media['url'] as String;
    print('GD media url: ${url.substring(0, url.length > 60 ? 60 : url.length)}...');
    expect(url, startsWith('https://'));

    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set('Range', 'bytes=0-4095');
      final resp = await req.close();
      final body = await resp.fold<List<int>>([], (a, b) => a..addAll(b));
      final type = resp.headers.contentType?.mimeType ?? '';
      print('GD url HTTP ${resp.statusCode} type=$type bytes=${body.length}');
      expect(type.contains('audio'), isTrue, reason: 'joox CDN 应返回 audio');
      expect(body.length, greaterThan(1000));
    } finally {
      client.close(force: true);
    }

    final lrc = await manager.resolveLyric(song);
    print('GD lyric length: ${lrc.length}');
    expect(lrc, isNotEmpty);
    expect(lrc.contains('[00:'), isTrue, reason: '应有 LRC 时间轴');
  }, timeout: const Timeout(Duration(seconds: 90)));

  test('e2e: home song falls through to GD joox (round 0, t2s match)', () async {
    final tmp = Directory.systemTemp.createTempSync('musicx_gdjoox_mock');
    addTearDown(() => tmp.deleteSync(recursive: true));
    File('${tmp.path}/gd_joox.js').writeAsStringSync(
        File('assets/plugins/gd_joox.js').readAsStringSync());
    // mock home plugin: search always hits, media always fails -> only GD can win
    final mockJs = [
      '"use strict";',
      'module.exports = {',
      '  platform: "腾讯音乐",',
      '  version: "0.0.1",',
      '  async search() { return { isEnd: true, data: [{ id: "tx001", title: "晴天", artist: "周杰伦", album: "叶惠美", duration: 269000 }] }; },',
      '  async getMediaSource() { throw new Error("mock always fails"); }',
      '};',
      '',
    ].join("\n");
    File('${tmp.path}/mock_tx.js').writeAsStringSync(mockJs);

    final manager = PluginManager(tmp);
    final result = await manager.search('晴天', platform: '腾讯音乐');
    final data = (result['data'] as List? ?? const [])
        .cast<Map<String, dynamic>>();
    expect(data, isNotEmpty);
    final song = Map<String, dynamic>.from(data.first);

    // GD rate limit: keep test 2 outside test 1's 10s window.
    await Future<void>.delayed(const Duration(seconds: 8));

    final media = await manager.resolveMediaSource(song);
    print('crossSource: ${media['crossSource']} url: ${media['url']}');
    expect(media['crossSource'], kGdJooxPlatform,
        reason: '第零轮应由 GD joox 接管(繁简归一后 周杰倫==周杰伦)');
    expect(media['url'] as String, startsWith('https://'));
  }, timeout: const Timeout(Duration(seconds: 90)));
}
