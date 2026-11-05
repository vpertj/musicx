import 'package:flutter/material.dart';

import 'package:musicx/ui/icons.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:musicx/core/download/download_controller.dart';
import 'package:musicx/models/music_item.dart';
import 'package:musicx/theme/musicx_style.dart';
import 'package:musicx/ui/widgets/playlist_picker.dart';

/// 弹出音质选择器并下载歌曲。
///
/// 下载成功后紧接着弹出「加入歌单」选择器(我喜欢的 / 已有歌单 / 新建歌单
/// 并加入),让用户当场把歌归档;直接关掉即跳过,不强制分类。
Future<void> showDownloadPicker(
  BuildContext context,
  WidgetRef ref,
  MusicItem song,
) async {
  final messenger = ScaffoldMessenger.of(context);

  final quality = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final scheme = Theme.of(ctx).colorScheme;
      final textTheme = Theme.of(ctx).textTheme;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 8),
              child: Text(
                '下载音质',
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Text(
                song.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            // 档位取值必须与音源插件的映射一致(内置酷我念心音源:
            // low→128k / standard→320k / high→flac / super→flac)。
            // 此前「标准」传 standard 实际拿到 320k、「高品」传 high 实际拿到
            // FLAC —— 标注与实际不符,用户以为选了无损其实选的是 320k。
            _QualityTile(
              label: '标准音质',
              sub: '128kbps · 体积小',
              value: 'low',
            ),
            _QualityTile(
              label: '高品质',
              sub: '320kbps · 推荐',
              value: 'standard',
            ),
            _QualityTile(
              label: '无损音质',
              sub: 'FLAC · 部分歌曲需要会员',
              value: 'super',
            ),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
  if (quality == null || !context.mounted) return;

  messenger.showSnackBar(SnackBar(content: Text('开始下载: ${song.title}…')));
  try {
    final path = await ref
        .read(downloadControllerProvider.notifier)
        .download(song, quality);
    if (!context.mounted) return;
    // 下载完成 → 引导归档歌单(可关闭跳过)
    await showPlaylistPicker(context, ref, song);
    messenger.showSnackBar(SnackBar(content: Text('✅ 已下载: $path')));
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('下载失败: $e')));
  }
}

class _QualityTile extends StatelessWidget {
  const _QualityTile({
    required this.label,
    required this.sub,
    required this.value,
  });

  final String label;
  final String sub;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          gradient: context.musicx.softGradient,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(
          AppIcons.download,
          color: context.musicx.isDeepSea
              ? const Color(0xFF071018)
              : Colors.white,
          size: 18,
        ),
      ),
      title: Text(label),
      subtitle: Text(
        sub,
        style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
      onTap: () => Navigator.pop(context, value),
    );
  }
}
