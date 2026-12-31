import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// 槽位内容：一张照片，或留白槽 + 文字。
@immutable
class SlotContent {
  const SlotContent.photo(this.photoId) : text = null;
  const SlotContent.blank(this.text) : photoId = null;

  final String? photoId;
  final String? text;

  @override
  bool operator ==(Object other) =>
      other is SlotContent && other.photoId == photoId && other.text == text;

  @override
  int get hashCode => Object.hash(photoId, text);
}

/// 单个槽位：圆角裁切 + 照片 cover 填充 + 留白槽文字。
///
/// 内容变化（切拍 / 切演示预设）时，新内容用 [fadeMs] 淡入并**盖在**旧内容之上，
/// 旧内容在淡入期间保持不透明 → 不会出现"两张都半透明"的暗帧；淡入结束后释放旧内容。
class SlotTile extends StatefulWidget {
  const SlotTile({
    super.key,
    required this.content,
    required this.blankFontSize,
    this.blankHPad = 40,
    this.fadeMs = 1200,
    this.borderRadius = 20,
  });

  final SlotContent content;

  /// 留白槽文字字号（设计 px）：主视觉 56 / 宽轮播槽 A 32 / 窄轮播槽 B、C 30。
  final double blankFontSize;

  /// 留白槽文字水平内边距（设计 px）：默认 40；窄槽（B/C）用 12 以多容一字。
  final double blankHPad;
  final int fadeMs;
  final double borderRadius;

  @override
  State<SlotTile> createState() => _SlotTileState();
}

class _SlotTileState extends State<SlotTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.fadeMs),
    value: 1,
  );
  late SlotContent _current = widget.content;
  SlotContent? _previous;

  @override
  void didUpdateWidget(covariant SlotTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.content == _current) return;
    _previous = _current;
    _current = widget.content;
    _fade.duration = Duration(milliseconds: widget.fadeMs);
    _fade.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted && _previous != null) {
        setState(() => _previous = null);
      }
    });
    setState(() {});
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  Widget _buildContent(SlotContent c) {
    final id = c.photoId;
    if (id != null) {
      return Image.asset(
        'assets/photos/$id.jpg',
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      );
    }
    return _BlankSlot(
      text: c.text ?? '',
      fontSize: widget.blankFontSize,
      hPad: widget.blankHPad,
    );
  }

  @override
  Widget build(BuildContext context) {
    final prev = _previous;
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (prev != null) _buildContent(prev),
          if (prev != null)
            FadeTransition(opacity: _fade, child: _buildContent(_current))
          else
            _buildContent(_current),
        ],
      ),
    );
  }
}

/// 留白槽：模板留白底 + 居中文字（≤40 字、≤3 行、行高 1.5）。
/// 展示时**不显示**"暂无图片"之类占位。
class _BlankSlot extends StatelessWidget {
  const _BlankSlot({
    required this.text,
    required this.fontSize,
    required this.hPad,
  });

  final String text;
  final double fontSize;
  final double hPad;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F1C18), SColors.blank],
        ),
      ),
      child: Center(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: Text(
            text,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: serifStyle(size: fontSize, height: 1.5),
          ),
        ),
      ),
    );
  }
}
