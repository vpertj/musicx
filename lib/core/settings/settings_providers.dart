import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musicx/core/settings/settings_store.dart';
import 'package:musicx/core/utils/app_paths.dart';
import 'package:musicx/theme/musicx_style.dart';

/// 当前搜索音源插件名;null 表示「自动」——按顺序尝试全部已装插件。
/// 由发现页音源切换条与「我的」页设置共同读写。
class SearchSourceNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? source) => state = source;
}

final searchSourceProvider = NotifierProvider<SearchSourceNotifier, String?>(
  SearchSourceNotifier.new,
);

/// 应用设置持久化文件(数据目录下 settings.json;macOS 为 ~/.musicx)。
/// 测试可 override 到临时文件,避免污染真实配置。
final settingsFileProvider = Provider<File>(
  (ref) => AppPaths.file('settings.json'),
);

/// 设置存储(合并写),所有设置项的落盘都经由它。
final settingsStoreProvider = Provider<SettingsStore>(
  (ref) => SettingsStore(ref.watch(settingsFileProvider)),
);

/// 界面主题(纸墨红 / 深海电台 / 奶油气泡),持久化到设置文件。
///
/// 三套主题各有固定的明暗(纸墨红/奶油是浅色,深海是深色),不再与旧的
/// light/dark 开关叠加,避免出现「原木色 + 深色模式」这种没设计过的组合。
class MusicxStyleController extends Notifier<MusicxStyle> {
  @override
  MusicxStyle build() {
    final map = ref.watch(settingsStoreProvider).readAll();
    return musicxStyleFromName(map['uiStyle'] as String?);
  }

  void select(MusicxStyle style) {
    if (state == style) return;
    state = style;
    ref.read(settingsStoreProvider).merge({'uiStyle': style.storageKey});
  }
}

final musicxStyleProvider =
    NotifierProvider<MusicxStyleController, MusicxStyle>(
      MusicxStyleController.new,
    );


/// 是否过滤翻唱/非原唱版本(默认开启)。
///
/// 用户诉求:内置音源结果里不要翻唱,尽量都是正版原唱。识别逻辑见
/// core/search/original_filter.dart;过滤后若为空会回退不过滤。
class HideCoversController extends Notifier<bool> {
  @override
  bool build() {
    final map = ref.watch(settingsStoreProvider).readAll();
    return map['hideCovers'] is bool ? map['hideCovers'] as bool : true;
  }

  void update(bool value) {
    state = value;
    ref.read(settingsStoreProvider).merge({'hideCovers': value});
  }
}

final hideCoversProvider =
    NotifierProvider<HideCoversController, bool>(HideCoversController.new);
