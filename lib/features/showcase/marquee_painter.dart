import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

/// 构造单行字幕 Paragraph（只排版一次，之后每帧只做 translate + drawParagraph）。
ui.Paragraph layoutMarqueeParagraph(
  String text, {
  double fontSize = 24,
  Color color = const Color(0xE6F4EFE4),
}) {
  final builder =
      ui.ParagraphBuilder(
          ui.ParagraphStyle(
            textDirection: TextDirection.ltr,
            fontSize: fontSize,
            fontWeight: FontWeight.w400,
            height: 1.0,
            maxLines: 1,
          ),
        )
        ..pushStyle(
          ui.TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.6,
            height: 1.0,
          ),
        )
        ..addText(text);
  return builder.build()
    ..layout(const ui.ParagraphConstraints(width: double.infinity));
}

/// 无缝滚动字幕：offset = (speed × t) % (W + gap)，同时画两份实现首尾衔接。
///
/// 全部以设计画布（1600×1000）坐标绘制；外层 FittedBox 等比缩放后，
/// 60 设计 px/s 自动换算为物理速度（iPad 2× → 1600×1000 下约 120 物理 px/s）。
/// 通过 `repaint: time` 每帧只重绘本字幕条，不触发 Widget 重建。
class MarqueePainter extends CustomPainter {
  MarqueePainter({
    required this.paragraph,
    required this.textWidth,
    required this.gapPx,
    required this.speedPxPerSec,
    required this.time,
  }) : super(repaint: time);

  final ui.Paragraph paragraph;
  final double textWidth;
  final double gapPx;
  final double speedPxPerSec;
  final ValueListenable<Duration> time;

  @override
  void paint(Canvas canvas, Size size) {
    final span = textWidth + gapPx;
    if (span <= 0) return;
    final seconds =
        time.value.inMicroseconds / Duration.microsecondsPerSecond;
    final offset = (seconds * speedPxPerSec) % span;
    final dy = (size.height - paragraph.height) / 2;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawParagraph(paragraph, Offset(-offset, dy));
    canvas.drawParagraph(paragraph, Offset(-offset + span, dy));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant MarqueePainter oldDelegate) =>
      oldDelegate.paragraph != paragraph ||
      oldDelegate.textWidth != textWidth ||
      oldDelegate.gapPx != gapPx ||
      oldDelegate.speedPxPerSec != speedPxPerSec;
}
