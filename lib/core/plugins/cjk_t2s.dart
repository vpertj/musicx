// Light traditional-to-simplified CJK normalization for cross-source matching.
// joox uses traditional Chinese script while mainland plugins use simplified;
// without this, the same song with the same artist would be script-variant
// mismatch (e.g. 周杰倫 vs 周杰伦) and GD round-0 cross-source matching never
// hits. Only common artist/title characters are covered; unknown chars pass
// through unchanged.
const Map<String, String> kT2sCommon = {
'倫': '伦', '鄧': '邓', '風': '风', '龍': '龙', '劉': '刘', '陳': '陈', '楊': '杨', '張': '张', '馬': '马', '黃': '黄', '葉': '叶', '趙': '赵', '許': '许', '謝': '谢', '羅': '罗', '蕭': '萧', '吳': '吴', '鍾': '钟', '賈': '贾', '馮': '冯', '蔣': '蒋', '韓': '韩', '樂': '乐', '聲': '声', '圓': '圆', '雲': '云', '記': '记', '愛': '爱', '夢': '梦', '東': '东', '車': '车', '門': '门', '開': '开', '間': '间', '時': '时', '無': '无', '邊': '边', '溫': '温', '麗': '丽', '廠': '厂', '個': '个', '們': '们', '這': '这', '裡': '里', '裏': '里', '婁': '娄', '齊': '齐', '潔': '洁', '靜': '静', '語': '语', '說': '说', '電': '电', '熱': '热', '戰': '战', '環': '环', '廣': '广', '慶': '庆', '應': '应', '臺': '台'
};

/// 繁→简逐字归一(未收录字保持原句样)。
String normalizeCjk(String s) => [
  for (final ch in s.split('')) kT2sCommon[ch] ?? ch
].join();
