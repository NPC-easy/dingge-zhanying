import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';

import 'package:dingge_zhanying/features/showcase/showcase_layout.dart';

void main() {
  group('resolveShowcaseLayout：母版选择与几何（规范04 布局与双端适配）', () {
    test('16:10（Android 2560×1600）：走基准母版，坐标与 M0 一致', () {
      final l = resolveShowcaseLayout(const Size(2560, 1600));
      expect(l.isWide, isTrue);
      expect(l.masterLabel, '16:10 母版');
      expect(l.canvasW, 1600);
      expect(l.canvasH, 1000);
      expect(
        [l.main.rect.x, l.main.rect.y, l.main.rect.w, l.main.rect.h],
        [25, 22, 915, 875],
      );
      expect(
        [l.slotA.rect.x, l.slotA.rect.y, l.slotA.rect.w, l.slotA.rect.h],
        [982, 22, 598, 471],
      );
      expect(l.slotB.blankFontSize, 30);
      expect(l.slotB.blankHPad, 12);
      expect(l.main.blankFontSize, 56);
      expect(l.captionBottom, 22);
    });

    test('iPad 12.9"（2732×2048 ≈ 4:3）：4:3 母版还原设计稿 1366×1024', () {
      final l = resolveShowcaseLayout(const Size(2732, 2048));
      expect(l.isWide, isFalse);
      expect(l.masterLabel, '4:3 母版');
      expect(l.canvasH, 1024);
      expect(l.canvasW, closeTo(1366, 0.01));

      // 线框 160×120 换算：边距 42.67 / 槽间距 34.13 / 轮播列宽 494.93
      const pad = 42.6666;
      const gap = 34.1333;
      const colW = 494.9333;
      expect(l.main.rect.x, closeTo(pad, 0.05));
      expect(l.main.rect.y, closeTo(pad, 0.05));
      expect(l.main.rect.w, closeTo(1366 - 2 * pad - gap - colW, 0.05));
      expect(l.main.rect.h, closeTo(1024 - 2 * pad, 0.05));
      expect(l.slotA.rect.x, closeTo(1366 - pad - colW, 0.05));
      expect(l.slotA.rect.w, closeTo(colW, 0.05));

      // 右侧三层堆叠：A / B / C 等宽等高、顶端与主视觉平齐、底端与主视觉对齐
      final slotH = (1024 - 2 * pad - 2 * gap) / 3;
      expect(l.slotA.rect.h, closeTo(slotH, 0.05));
      expect(l.slotB.rect.h, closeTo(slotH, 0.05));
      expect(l.slotC.rect.h, closeTo(slotH, 0.05));
      expect(l.slotB.rect.y - (l.slotA.rect.y + l.slotA.rect.h), closeTo(gap, 0.05));
      expect(l.slotC.rect.y - (l.slotB.rect.y + l.slotB.rect.h), closeTo(gap, 0.05));
      expect(l.slotA.rect.y, closeTo(l.main.rect.y, 0.05));
      expect(l.slotC.rect.y + l.slotC.rect.h, closeTo(l.main.rect.y + l.main.rect.h, 0.05));
      expect(l.slotA.rect.y + l.slotA.rect.h, lessThan(l.slotB.rect.y));

      // 底栏与主视觉 / 轮播列底边对齐（覆盖在槽位底部之上），左右与内容同边距
      expect(l.bottomBar.h, kBarH);
      expect(l.bottomBar.x, closeTo(pad, 0.05));
      expect(l.bottomBar.w, closeTo(1366 - 2 * pad, 0.05));
      expect(l.bottomBar.y + l.bottomBar.h, closeTo(l.main.rect.y + l.main.rect.h, 0.05));
      // 标题让开底栏
      expect(l.captionBottom, kBarH + 22);
      // 控制面板在底栏上方，不重叠
      expect(l.controlPanelTop + 52, lessThan(l.bottomBar.y));
    });

    test('iPad Air 5（1180×820，宽高比 1.439）：4:3 家族母版与屏幕同比例 → 满屏无黑边', () {
      final l = resolveShowcaseLayout(const Size(1180, 820));
      expect(l.isWide, isFalse);
      expect(l.canvasW / l.canvasH, closeTo(1180 / 820, 1e-9));
      // 画布宽度随屏幕展开：多出的宽度全部给固定主视觉（全屏比例 1.439 → 1473.6）
      expect(l.canvasW, closeTo(1024 * 1180 / 820, 0.01));
      expect(l.main.rect.w, closeTo(1024 * 1180 / 820 - 614.4, 0.05));
      // 轮播列仍为 495 宽，三层堆叠
      expect(l.slotA.rect.w, closeTo(494.93, 0.05));
      expect(l.slotC.rect.y + l.slotC.rect.h, closeTo(l.main.rect.y + l.main.rect.h, 0.05));
      // 主视觉右侧与轮播列之间留 34 的间隙
      expect(l.slotA.rect.x - (l.main.rect.x + l.main.rect.w), closeTo(34.13, 0.05));
    });

    test('16:9 走基准母版；竖屏 / 过窄窗口夹到 1.30 兜底，主视觉仍为正宽度', () {
      expect(resolveShowcaseLayout(const Size(2560, 1440)).isWide, isTrue);
      expect(resolveShowcaseLayout(const Size(1600, 1000)).isWide, isTrue);

      final portrait = resolveShowcaseLayout(const Size(820, 1180));
      expect(portrait.isWide, isFalse);
      expect(portrait.canvasW / portrait.canvasH, closeTo(1.30, 1e-9));
      expect(portrait.main.rect.w, greaterThan(0));

      final tiny = resolveShowcaseLayout(const Size(320, 480));
      expect(tiny.main.rect.w, greaterThan(0));
    });

    test('4:3 母版留白槽样式：主视觉 56/40，三个等宽轮播槽 32/40', () {
      final l = resolveShowcaseLayout(const Size(2732, 2048));
      expect(l.main.blankFontSize, 56);
      expect(l.main.blankHPad, 40);
      for (final id in ['A', 'B', 'C']) {
        expect(l.carousel(id).blankFontSize, 32);
        expect(l.carousel(id).blankHPad, 40);
      }
    });
  });
}
