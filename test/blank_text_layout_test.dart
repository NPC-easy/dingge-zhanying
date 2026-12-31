import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dingge_zhanying/core/theme.dart';

/// 留白文字排版回归（2026-12-31 窄槽断行调整）：
/// 用真实思源宋体测量行数，锁死 B/C 窄槽 30px + 水平内边距 12 的配置。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final loader = FontLoader('SourceHanSerifSC')
      ..addFont(rootBundle.load('assets/fonts/SourceHanSerifCN-Bold.otf'));
    await loader.load();
  });

  TextPainter layout(String text, double size, double maxWidth) {
    return TextPainter(
      text: TextSpan(text: text, style: serifStyle(size: size)),
      textDirection: TextDirection.ltr,
      maxLines: 3,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);
  }

  test('演示 B 窄槽第二行 8 字在 30px + 内边距 12 下单行放下', () {
    // B 槽 282 宽、C 槽 298 宽，减去左右各 12
    for (final width in const [258.0, 274.0]) {
      final tp = layout('留给山色与文字。', 30, width);
      expect(tp.computeLineMetrics().length, 1, reason: '可用宽 $width');
      expect(tp.didExceedMaxLines, isFalse);
    }
  });

  test('旧配置 32px + 内边距 40 会把 8 字拆成两行（问题复现）', () {
    final tp = layout('留给山色与文字。', 32, 298 - 80);
    expect(tp.computeLineMetrics().length, 2);
  });

  test('主视觉 56px：演示 C 文案 7 字单行放下，超长文案截断在 3 行', () {
    final line = layout('留作一生的纪念', 56, 915 - 80);
    expect(line.computeLineMetrics().length, 1);

    // 835 / 56 ≈ 14 字/行，3 行容量约 42 字；45 字必然触发省略号
    final long = layout('山' * 45, 56, 915 - 80);
    expect(long.computeLineMetrics().length, 3);
    expect(long.didExceedMaxLines, isTrue);
  });
}
