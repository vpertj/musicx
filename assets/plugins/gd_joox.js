"use strict";
Object.defineProperty(exports, "__esModule", { value: true });

// GD 音乐台公开 API 的 joox 源插件(实测 2026-12-24)。
//
// 为什么选 joox:GD 的 netease 源搜索返回以翻唱为主、正版拿不到播放地址;
// joox 源搜索正版优先(周杰倫/鄧紫棋等正主排第一),320k mp3 与 flac 完整曲目
// 都能取流,歌词/封面齐全,免登录。接口文档:https://music-api.gdstudio.xyz/api.php
// 注意:可用源列表与限频是动态的(文档页 2026-12-12 更新:当前限频 10s≤5 次、
// 1min≤10 次),落地前以文档页为准。宿主侧(PluginManager)已对后台播放解析做
// 节流与静默回退;本插件不重试、不并发,避免放大限频。
const axios_1 = require("axios");
const he = require("he");

const API = "https://music-api.gdstudio.xyz/api.php";
const SOURCE = "joox";

// 音质 → GD br 参数。joox 的 br:128/192/320 mp3,999=flac 无损;
// 740(Hi-Res)在 joox 上不一定有资源,high/super 统一要 flac,拿不到时插件
// 内部降级 320k 再 128k,不把「无无损」当成失败抛给宿主。
const BR_MAP = {
  low: "128",
  standard: "320",
  high: "999",
  super: "999",
};

// 封面直链:必须用 pic_id(搜索结果自带),实测(2026-12-25)用歌曲 id 拼
// image.joox.com/JOOXcover/0/<id>/300 会 404;pic_id 模式 200 image/jpeg。
// 搜索结果直接带上,不额外消耗 GD API 限频。
function coverUrl(id) {
  return "https://image.joox.com/JOOXcover/0/" + encodeURIComponent(id) + "/300";
}

function formatMusicItem(_) {
  const id = _.id;
  return {
    id: id,
    title: he.decode(_.name || ""),
    artist: (_.artist || []).join(","),
    album: he.decode(_.album || ""),
    artwork: _.pic_id ? coverUrl(_.pic_id) : undefined,
  };
}

async function searchMusic(query, page) {
  const res = (
    await axios_1.default({
      method: "get",
      url: API,
      params: {
        types: "search",
        source: SOURCE,
        name: query,
        count: 30,
        pages: page,
      },
    })
  ).data;
  const list = Array.isArray(res) ? res : [];
  return {
    isEnd: list.length < 30,
    data: list.map(formatMusicItem),
  };
}

// br 逐级降级:请求的无损拿不到时 GD 返回空 url,降到 320k(几乎必有其资源),
// 再不行 128k。只在无损缺失时多花一次 API 调用。
const BR_FALLBACK = { "999": ["999", "320", "128"], "320": ["320"], "128": ["128"] };

async function getMediaSource(musicItem, quality) {
  const songId = (musicItem && (musicItem.id || musicItem.songId)) || "";
  if (!songId) throw new Error("找不到歌曲ID");
  const br = BR_MAP[quality] || "320";
  let lastError;
  for (const b of BR_FALLBACK[br] || [br]) {
    try {
      const res = (
        await axios_1.default({
          method: "get",
          url: API,
          params: { types: "url", source: SOURCE, id: songId, br: b },
        })
      ).data;
      const url = res && res.url;
      if (url) return { url: url };
    } catch (e) {
      lastError = e;
    }
  }
  if (lastError) throw lastError;
  throw new Error("GD音乐台未返回可播地址");
}

async function getLyric(musicItem) {
  const songId = (musicItem && (musicItem.id || musicItem.songId)) || "";
  if (!songId) return undefined;
  const res = (
    await axios_1.default({
      method: "get",
      url: API,
      params: { types: "lyric", source: SOURCE, id: songId },
    })
  ).data;
  const raw = res && res.lyric;
  if (!raw) return undefined;
  return { rawLrc: raw };
}

module.exports = {
  platform: "GD音乐台(joox)",
  author: "GD Studio",
  version: "1.0.1",
  appVersion: ">0.1.0-alpha.0",
  srcUrl: "https://raw.githubusercontent.com/ThomasBy2025/musicfree/main/plugins/gd_joox.js",
  cacheControl: "no-cache",
  supportedSearchType: ["music"],
  async search(query, page, type) {
    if (type === "music") return await searchMusic(query, page);
  },
  getMediaSource,
  getLyric,
};
