import 'dart:ui' show Size;

/// 展示态两套母版（设计稿 屏01 与 规范04「04 布局与双端适配」）。
///
/// - **16:10 基准母版**：1600×1000 固定画布，主视觉 + 右侧 A（宽）/ B、C（窄）四槽位。
///   屏幕宽高比 ≥ [kMasterWideMinAspect] 时使用（Android 平板 2560×1600 等）。
/// - **4:3 家族母版**：右侧轮播区改为三层堆叠（A / B / C 等宽等高），高固定 1024 设计单位、
///   宽随实际宽高比展开。12.9" iPad（1.334）时恰为设计稿的 1366×1024；iPad Air 5（1.439）
///   时画布为 1473×1024，与屏幕同比例 → 满屏、无黑边。
const double kMasterWideMinAspect = 1.52;

/// 4:3 家族母版的高度基准（设计稿 规范04：4:3 适配 · 1366 × 1024）。
const double k43RefH = 1024;

/// 4:3 线框（160×120）中每个线框单位对应的设计 px。
const double _u43 = k43RefH / 120; // 8.5333…

/// 底栏高度（设计 px），两套母版一致。
const double kBarH = 74;

/// 槽位/控件的矩形（设计 px）。
class SlotRect {
  const SlotRect(this.x, this.y, this.w, this.h);
  final double x, y, w, h;
}

/// 单个槽位的几何 + 留白文字样式 + 角标偏移。
class SlotSpec {
  const SlotSpec({
    required this.rect,
    required this.blankFontSize,
    required this.blankHPad,
    required this.pillLeft,
    required this.pillTop,
  });

  final SlotRect rect;

  /// 留白槽文字字号（设计 px）：主视觉 56 / 宽槽 32 / 窄槽 30（见选型方案 3.2⑦）。
  final double blankFontSize;

  /// 留白槽文字水平内边距（设计 px）：宽槽 40 / 窄槽 12。
  final double blankHPad;

  /// 角标（固定主视觉 / 轮播 xx/xx）相对槽位左上角的偏移。
  final double pillLeft, pillTop;
}

/// 一次布局解析的结果：画布尺寸 + 四槽位 + 底栏 + 控制面板位置。
class ShowcaseLayout {
  const ShowcaseLayout({
    required this.isWide,
    required this.canvasW,
    required this.canvasH,
    required this.main,
    required this.slotA,
    required this.slotB,
    required this.slotC,
    required this.bottomBar,
    required this.controlPanelTop,
    required this.captionBottom,
  });

  /// true = 16:10 基准母版；false = 4:3 家族（三层堆叠）母版。
  final bool isWide;

  final double canvasW, canvasH;
  final SlotSpec main, slotA, slotB, slotC;

  /// 底部字幕栏矩形（字幕常显）。
  final SlotRect bottomBar;

  /// 控制面板（演示数据切换 + 指标）顶边：底栏上方 14 设计 px。
  final double controlPanelTop;

  /// 主视觉右下标题距槽位底边的距离：16:10 为 22；4:3 需让开覆盖在槽位底部的字幕栏。
  final double captionBottom;

  String get masterLabel => isWide ? '16:10 母版' : '4:3 母版';

  SlotSpec carousel(String slotId) =>
      slotId == 'A' ? slotA : (slotId == 'B' ? slotB : slotC);

  /// 16:10 基准母版（设计稿 屏01）。
  factory ShowcaseLayout.wide() => const ShowcaseLayout(
        isWide: true,
        canvasW: 1600,
        canvasH: 1000,
        main: SlotSpec(
          rect: SlotRect(25, 22, 915, 875),
          blankFontSize: 56,
          blankHPad: 40,
          pillLeft: 30,
          pillTop: 98,
        ),
        slotA: SlotSpec(
          rect: SlotRect(982, 22, 598, 471),
          blankFontSize: 32,
          blankHPad: 40,
          pillLeft: 29,
          pillTop: 98,
        ),
        slotB: SlotSpec(
          rect: SlotRect(982, 510, 282, 386),
          blankFontSize: 30,
          blankHPad: 12,
          pillLeft: 29,
          pillTop: 30,
        ),
        slotC: SlotSpec(
          rect: SlotRect(1282, 510, 298, 386),
          blankFontSize: 30,
          blankHPad: 12,
          pillLeft: 29,
          pillTop: 30,
        ),
        bottomBar: SlotRect(20, 908, 1560, 74),
        controlPanelTop: 842,
        captionBottom: 22,
      );

  /// 4:3 家族母版（设计稿 规范04 的 4:3 线框 160×120 等比放大到高 1024）：
  /// 四周边距 5 单位、主视觉 ↔ 轮播列间距 4、槽位间距 4、轮播列宽 58，
  /// 三个轮播槽等分剩余高度；底栏与主视觉/轮播列底边对齐并覆盖在槽位底部之上
  /// （与 16:10 设计稿底栏压在画面底部的做法一致）。
  ///
  /// [aspect] 为画布宽高比（调用方已夹在 1.30–1.52）。
  factory ShowcaseLayout.stacked(double aspect) {
    const h = k43RefH;
    const pad = 5 * _u43; // 42.67
    const gap = 4 * _u43; // 34.13
    const colW = 58 * _u43; // 494.93
    final w = h * aspect;
    const contentH = h - 2 * pad; // 938.67
    const slotH = (contentH - 2 * gap) / 3; // 290.13
    final mainW = w - 2 * pad - gap - colW; // 1366 时 = 751.6
    final colX = w - pad - colW;
    final barY = h - pad - kBarH; // 907.33

    // 轮播列三个槽位等宽（≈495 设计 px）→ 按宽槽处理（32 / 内边距 40）。
    SlotSpec slotSpec(double y) => SlotSpec(
          rect: SlotRect(colX, y, colW, slotH),
          blankFontSize: 32,
          blankHPad: 40,
          pillLeft: 30,
          pillTop: 30,
        );

    return ShowcaseLayout(
      isWide: false,
      canvasW: w,
      canvasH: h,
      main: SlotSpec(
        rect: SlotRect(pad, pad, mainW, contentH),
        blankFontSize: 56,
        blankHPad: 40,
        pillLeft: 30,
        pillTop: 30,
      ),
      slotA: slotSpec(pad),
      slotB: slotSpec(pad + slotH + gap),
      slotC: slotSpec(pad + 2 * (slotH + gap)),
      bottomBar: SlotRect(pad, barY, w - 2 * pad, kBarH),
      controlPanelTop: barY - 52 - 14,
      captionBottom: kBarH + 22,
    );
  }
}

/// 按视口逻辑尺寸选母版：
/// - 宽高比 ≥ 1.52（16:10 / 16:9 系）→ 16:10 基准母版（contain 缩放居中）；
/// - 否则走 4:3 家族母版（宽度随屏幕展开；宽高比夹在 1.30–1.52，极端窗口仍等比居中）。
ShowcaseLayout resolveShowcaseLayout(Size viewport) {
  if (viewport.width <= 0 || viewport.height <= 0) {
    return ShowcaseLayout.wide();
  }
  final aspect = viewport.width / viewport.height;
  if (aspect >= kMasterWideMinAspect) return ShowcaseLayout.wide();
  return ShowcaseLayout.stacked(aspect.clamp(1.30, 1.52).toDouble());
}
