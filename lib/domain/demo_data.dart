/// M0 演示数据：设计稿里的 6 张轮播样张 + 固定主视觉「云海之约」。
class DemoPhoto {
  const DemoPhoto(this.id, this.name, this.caption, this.sub);

  /// 同时是资源文件名：`assets/photos/<id>.jpg`
  final String id;
  final String name;

  /// 主视觉角标（仅固定位显示）
  final String caption;
  final String sub;
}

abstract final class DemoData {
  static String assetOf(String photoId) => 'assets/photos/$photoId.jpg';

  static const photos = <DemoPhoto>[
    DemoPhoto('p00_yunhai_zhiyue', '云海之约', '云海之约', '光明顶 · 06:12 晨光'),
    DemoPhoto('p01_shanji_riluo', '山脊日落', '', ''),
    DemoPhoto('p02_guzhen_chenwu', '古镇晨雾', '', ''),
    DemoPhoto('p03_tianchi_jingjie', '天池镜界', '', ''),
    DemoPhoto('p04_shanye_jiaren', '山野佳人', '', ''),
    DemoPhoto('p05_linjian_chenguang', '林间晨光', '', ''),
    DemoPhoto('p06_xinghe_weizheng', '星河为证', '', ''),
  ];

  static DemoPhoto byId(String id) => photos.firstWhere((p) => p.id == id);
}

/// 轮播槽位顺序（对应设计稿的「轮播 01 / 02 / 03」）。
const kSlotIds = ['A', 'B', 'C'];

const kPlanTitle = '云海日出 · 客片展映';

const kMarqueeText =
    '云海为幕，山河为证  ·  山野映画景区旅拍  ·  今日光明顶拍摄档期开放预约  ·  客片取景地：始信峰 / 西海大峡谷 / 天池  ·  把此刻的山色，留作一生的纪念  ·  ';

/// 演示预设：A 满槽轮播 / B 2 张 + 留白槽文字 / C 0 张全留白。
class DemoPreset {
  const DemoPreset({
    required this.id,
    required this.title,
    required this.chipLabel,
    required this.desc,
    required this.fixedPhotoId,
    this.fixedBlankText = '',
    required this.carouselPhotoIds,
    this.blankTextBySlot = const {},
  });

  final String id;
  final String title;
  final String chipLabel;
  final String desc;

  /// null 表示固定主视觉位留白。
  final String? fixedPhotoId;
  final String fixedBlankText;
  final List<String> carouselPhotoIds;

  /// 留白槽文字：槽位 A/B/C → 文案（≤40 字、最多 3 行）。
  final Map<String, String> blankTextBySlot;

  String blankTextFor(String slotId) => blankTextBySlot[slotId] ?? '';
}

const kDemoPresets = <DemoPreset>[
  DemoPreset(
    id: 'six',
    title: '演示 A · 6 张满槽',
    chipLabel: '6 张 · 满槽',
    desc: '固定 1 张 + 轮播 6 张 · 每 3 秒同步切换 · 18 秒一圈（k=0 为 01 / 02 / 03）',
    fixedPhotoId: 'p00_yunhai_zhiyue',
    carouselPhotoIds: [
      'p01_shanji_riluo',
      'p02_guzhen_chenwu',
      'p03_tianchi_jingjie',
      'p04_shanye_jiaren',
      'p05_linjian_chenguang',
      'p06_xinghe_weizheng',
    ],
  ),
  DemoPreset(
    id: 'two',
    title: '演示 B · 2 张 + 留白槽文字',
    chipLabel: '2 张 + 留白',
    desc: '轮播槽 A=山脊日落、B=古镇晨雾、C=留白（显示文字）· 不轮播 · 字幕照常滚动',
    fixedPhotoId: 'p00_yunhai_zhiyue',
    carouselPhotoIds: ['p01_shanji_riluo', 'p02_guzhen_chenwu'],
    blankTextBySlot: {'C': '留白处，\n留给山色与文字。'},
  ),
  DemoPreset(
    id: 'zero',
    title: '演示 C · 0 张全留白',
    chipLabel: '0 张 · 全留白',
    desc: '4 个槽位全部留白：主视觉 56px、轮播槽 32px 文字居中，底部字幕照常滚动',
    fixedPhotoId: null,
    fixedBlankText: '山野映画\n把此刻的山色，\n留作一生的纪念',
    carouselPhotoIds: [],
    blankTextBySlot: {'A': '云海为幕', 'B': '山河为证', 'C': '光影成诗'},
  ),
];
