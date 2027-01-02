import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dingge_zhanying/domain/demo_data.dart';
import 'package:dingge_zhanying/features/showcase/showcase_layout.dart';
import 'package:dingge_zhanying/features/showcase/showcase_page.dart';
import 'package:dingge_zhanying/features/showcase/slot_tile.dart';

void main() {
  Future<void> pumpShowcase(WidgetTester tester, DemoPreset preset) async {
    await tester.pumpWidget(
      MaterialApp(home: ShowcasePage(preset: preset)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('展示态：三套演示数据都能渲染（固定位 / 轮播角标 / 留白文字）', (tester) async {
    tester.view.physicalSize = const Size(2560, 1600);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    // 演示 A：6 张满槽
    await pumpShowcase(tester, kDemoPresets[0]);
    expect(find.text('固定主视觉'), findsOneWidget);
    expect(find.text('轮播 01 / 06'), findsOneWidget);
    expect(find.text('轮播 02 / 06'), findsOneWidget);
    expect(find.text('轮播 03 / 06'), findsOneWidget);
    expect(find.text('正在展示'), findsOneWidget);
    expect(find.text('云海之约'), findsOneWidget);

    // 演示 B：2 张 + 留白槽文字（不轮播，留白槽无角标）
    await tester.pumpWidget(const SizedBox());
    await pumpShowcase(tester, kDemoPresets[1]);
    expect(find.text('轮播 01 / 02'), findsOneWidget);
    expect(find.text('轮播 02 / 02'), findsOneWidget);
    expect(find.text('轮播 03 / 02'), findsNothing);
    expect(find.text('留白处，\n留给山色与文字。'), findsOneWidget);

    // 演示 C：0 张全留白
    await tester.pumpWidget(const SizedBox());
    await pumpShowcase(tester, kDemoPresets[2]);
    expect(find.text('定格展映\n把此刻的山色，\n留作一生的纪念'), findsOneWidget);
    expect(find.text('云海为幕'), findsOneWidget);
    expect(find.text('山河为证'), findsOneWidget);
    expect(find.text('光影成诗'), findsOneWidget);
    expect(find.textContaining('轮播 0'), findsNothing);

    // 留白字号与内边距（2026-12-31 调整）：主视觉 56 / 宽槽 A 32·40 / 窄槽 B、C 30·12
    SlotTile tileOf(String key) =>
        tester.widget<SlotTile>(find.byKey(ValueKey(key)));
    expect(tileOf('main').blankFontSize, 56);
    expect(tileOf('main').blankHPad, 40);
    expect(tileOf('carousel-A').blankFontSize, 32);
    expect(tileOf('carousel-A').blankHPad, 40);
    expect(tileOf('carousel-B').blankFontSize, 30);
    expect(tileOf('carousel-B').blankHPad, 12);
    expect(tileOf('carousel-C').blankFontSize, 30);
    expect(tileOf('carousel-C').blankHPad, 12);
    expect(
      tester.widget<Text>(find.text('云海为幕')).style?.fontSize,
      32, // A 为宽槽（598 设计 px），保持 32
    );
    expect(
      tester.widget<Text>(find.text('山河为证')).style?.fontSize,
      30, // B/C 为窄槽，落 30
    );

    // 控制层显示母版名（2560×1600 = 16:10 → 16:10 基准母版）
    await tester.tapAt(const Offset(640, 400));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('16:10 母版'), findsOneWidget);
    expect(find.textContaining('掉帧'), findsOneWidget);

    // 卸载页面触发 dispose（取消定时器 / ticker / 释放常亮）
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('iPad Air 5 逻辑尺寸 1180×820：4:3 家族母版满屏，三套预设无溢出异常', (tester) async {
    // iPad Air 5：2360×1640 @2x → 1180×820 逻辑 pt（宽高比 1.439 < 1.52）；
    // 走 4:3 家族母版：画布 1473.6×1024 与屏幕同比例，满屏无黑边、右侧三层堆叠。
    tester.view.physicalSize = const Size(2360, 1640);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    for (final preset in kDemoPresets) {
      await tester.pumpWidget(MaterialApp(home: ShowcasePage(preset: preset)));
      await tester.pump(const Duration(milliseconds: 50));
      // 布局溢出（overflow）在测试中会被记录为 FlutterError，由 takeException 取出。
      expect(
        tester.takeException(),
        isNull,
        reason: '预设 ${preset.id} 在 iPad Air 5 逻辑尺寸下渲染异常',
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  testWidgets('iPad Air 5 1180×820：右侧三层堆叠几何正确、满屏无黑边、控制层标 4:3 母版', (tester) async {
    tester.view.physicalSize = const Size(2360, 1640);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: ShowcasePage(preset: kDemoPresets[0])),
    );
    await tester.pump(const Duration(milliseconds: 50));

    const view = Size(1180, 820);
    final layout = resolveShowcaseLayout(view);
    expect(layout.isWide, isFalse);
    final scale = view.height / layout.canvasH; // 画布与屏幕同比例 → 高方向恰好占满

    Rect tileRect(String key) => tester.getRect(find.byKey(ValueKey(key)));
    Rect expected(SlotRect r) =>
        Rect.fromLTWH(r.x * scale, r.y * scale, r.w * scale, r.h * scale);

    final main = tileRect('main');
    final a = tileRect('carousel-A');
    final b = tileRect('carousel-B');
    final c = tileRect('carousel-C');

    final em = expected(layout.main.rect);
    expect(main.left, closeTo(em.left, 0.5));
    expect(main.top, closeTo(em.top, 0.5));
    expect(main.width, closeTo(em.width, 0.5));
    expect(main.height, closeTo(em.height, 0.5));
    expect(a.top, closeTo(expected(layout.slotA.rect).top, 0.5));
    expect(a.left, closeTo(expected(layout.slotA.rect).left, 0.5));
    expect(c.bottom, closeTo(expected(layout.slotC.rect).bottom, 0.5));

    // 右侧三层堆叠：A 在 B 上、B 在 C 上，等宽等高；主视觉与轮播列并排不重叠
    expect(a.top, lessThan(b.top));
    expect(b.top, lessThan(c.top));
    expect(a.width, closeTo(c.width, 0.01));
    expect(a.height, closeTo(b.height, 0.01));
    expect(main.right, lessThan(a.left));
    // 满屏：最右槽位到屏幕右缘只剩母版边距（约 34pt），不再是 16:10 的上下黑边
    expect(view.width - c.right, closeTo(layout.main.rect.x * scale, 0.8));
    expect(c.bottom, closeTo(view.height - layout.main.rect.y * scale, 0.8));

    expect(find.text('轮播 01 / 06'), findsOneWidget);
    expect(find.text('轮播 03 / 06'), findsOneWidget);

    // 控制层显示母版名（4:3 母版）
    await tester.tapAt(const Offset(200, 300));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.textContaining('4:3 母版'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('12.9" iPad 2732×2048：4:3 母版即设计稿 1366×1024，标题让开底栏不遮挡', (tester) async {
    tester.view.physicalSize = const Size(2732, 2048);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(home: ShowcasePage(preset: kDemoPresets[0])),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull);

    final layout = resolveShowcaseLayout(const Size(1366, 1024));
    expect(layout.canvasW, closeTo(1366, 0.01));

    // 标题位于底栏上缘之上：标题底边 ≤ 底栏顶边
    final caption = tester.getRect(find.text('云海之约'));
    final bar = tester.getRect(find.text('正在展示')); // 底栏内文字，用作底栏位置参照
    expect(caption.bottom, lessThan(bar.top));

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}
