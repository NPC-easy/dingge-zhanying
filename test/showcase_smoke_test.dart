import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dingge_zhanying/domain/demo_data.dart';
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

    // 卸载页面触发 dispose（取消定时器 / ticker / 释放常亮）
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('iPad Air 5 逻辑尺寸 1180×820：contain 缩放后三套预设无溢出异常', (tester) async {
    // iPad Air 5：2360×1640 @2x → 1180×820 逻辑 pt（宽高比 1.439）；
    // 16:10 画布按宽缩放 0.7375，画布 1180×737.5，上下各留 41.25pt 黑边。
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
}
