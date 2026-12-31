import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../core/keep_awake.dart';
import '../../core/theme.dart';
import '../../domain/demo_data.dart';
import '../../domain/schedule.dart';
import 'marquee_painter.dart';
import 'slot_tile.dart';

/// 设计画布：16:10（1600×1000）。在任意屏幕上等比缩放居中（FittedBox contain）。
const double kCanvasW = 1600;
const double kCanvasH = 1000;

/// 槽位与底栏矩形（设计稿 屏01 / 规范04，设计 px）。
class _Box {
  const _Box(this.x, this.y, this.w, this.h);
  final double x, y, w, h;
}

const _mainBox = _Box(25, 22, 915, 875);
const _slotABox = _Box(982, 22, 598, 471);
const _slotBBox = _Box(982, 510, 282, 386);
const _slotCBox = _Box(1282, 510, 298, 386);

/// 轮播节奏与字幕参数（设计规范）。
const int kIntervalMs = 3000;
const int kFadeMs = 1200;
const double kMarqueeSpeed = 60; // 设计 px/s
const double kMarqueeGap = 72; // 两段字幕之间留白（设计 px）

/// 展示态：固定主视觉 + 3 槽轮播 + 底部滚动字幕 + 常亮 / 沉浸 / 后台续播。
///
/// 单一时钟 [_ticker] 同时驱动轮播与字幕：`_elapsed` 是"有效播放时间"，
/// 用户暂停 / 切后台时不走表，恢复后从原位置续播、不重置相位。
class ShowcasePage extends StatefulWidget {
  const ShowcasePage({super.key, required this.preset});

  final DemoPreset preset;

  @override
  State<ShowcasePage> createState() => _ShowcasePageState();
}

class _ShowcasePageState extends State<ShowcasePage>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // ---- 时钟与调度 ----
  late final Ticker _ticker;
  final ValueNotifier<Duration> _elapsed = ValueNotifier(Duration.zero);
  Duration _lastStamp = Duration.zero;
  bool _tickerRunning = false;
  bool _userPaused = false;
  bool _foreground = true;
  bool _booted = false;

  late DemoPreset _preset;
  late SchedulePlan _plan;
  int _tickIndex = 0;

  // ---- 字幕（只排版一次） ----
  late final ui.Paragraph _marqueePara;
  late final double _marqueeWidth;

  // ---- 控制层 ----
  bool _chromeVisible = false;
  Timer? _hideTimer;
  String _clockText = '';
  String _dateText = '';

  // ---- 指标（展示在控制面板，供 2h 拷机自检） ----
  Timer? _statsTimer;
  int _frames = 0;
  int _jankFrames = 0;
  int _lastFrames = 0;
  int _lastJank = 0;
  double _fps = 0;
  double _jankRate = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
    _preset = widget.preset;
    _plan = compileSchedule(
      slotIds: kSlotIds,
      photoIds: _preset.carouselPhotoIds,
    );
    _marqueePara = layoutMarqueeParagraph(kMarqueeText);
    _marqueeWidth = _marqueePara.longestLine;
    _refreshClock();
    _statsTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _onSecond(),
    );
    SchedulerBinding.instance.addTimingsCallback(_onTimings);
    WidgetsBinding.instance.addPostFrameCallback((_) => _boot());
  }

  // ---------------------------------------------------------------- 生命周期

  Future<void> _boot() async {
    if (!mounted) return;
    // 首帧 ≤ 500ms：先把首拍 4 张图解码进缓存，再启动时钟
    await _precacheTick(0);
    if (!mounted) return;
    final fixedId = _preset.fixedPhotoId;
    if (fixedId != null) {
      await _precacheAsset(fixedId);
    }
    if (!mounted) return;
    _booted = true;
    if (_plan.tickCount > 1) {
      unawaited(_precacheTick(1));
    }
    await KeepAwake.set(true);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    if (!mounted) return;
    _syncTicker();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_booted) {
      // 切后台：停表 + 释放常亮；回前台：重新置常亮 + 从暂停点续播
      KeepAwake.set(_foreground);
    }
    _syncTicker();
    if (_foreground && _chromeVisible) {
      _restartHideTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    SchedulerBinding.instance.removeTimingsCallback(_onTimings);
    _hideTimer?.cancel();
    _statsTimer?.cancel();
    _ticker.dispose();
    _elapsed.dispose();
    unawaited(KeepAwake.set(false));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    unawaited(SystemChrome.setPreferredOrientations(DeviceOrientation.values));
    super.dispose();
  }

  // ---------------------------------------------------------------- 时钟

  void _onTick(Duration stamp) {
    final delta = stamp - _lastStamp;
    _lastStamp = stamp;
    final next = _elapsed.value + delta;
    _elapsed.value = next; // 字幕层通过 repaint 监听，不触发 setState
    if (_plan.tickCount > 1) {
      final k = (next.inMilliseconds ~/ kIntervalMs) % _plan.tickCount;
      if (k != _tickIndex) {
        setState(() => _tickIndex = k);
        unawaited(_precacheTick((k + 1) % _plan.tickCount));
      }
    }
  }

  void _startTicker() {
    if (_tickerRunning) return;
    _lastStamp = Duration.zero;
    _ticker.start();
    _tickerRunning = true;
  }

  void _stopTicker() {
    if (!_tickerRunning) return;
    _ticker.stop();
    _tickerRunning = false;
  }

  void _syncTicker() {
    final shouldRun = _boosted && !_userPaused;
    if (shouldRun) {
      _startTicker();
    } else {
      _stopTicker();
    }
  }

  /// 前台且已完成预热
  bool get _boosted => _foreground && _booted;

  // ---------------------------------------------------------------- 预加载

  Future<void> _precacheAsset(String photoId) async {
    if (!mounted) return;
    try {
      await precacheImage(AssetImage(DemoData.assetOf(photoId)), context);
    } catch (_) {
      // 单张失败不阻塞展示
    }
  }

  Future<void> _precacheTick(int tickIndex) async {
    if (tickIndex < 0 || tickIndex >= _plan.tickCount) return;
    final tick = _plan.ticks[tickIndex];
    for (final photoId in tick.values) {
      if (photoId == null) continue;
      await _precacheAsset(photoId);
    }
  }

  // ---------------------------------------------------------------- 控制层

  void _refreshClock() {
    final now = DateTime.now();
    _clockText =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    _dateText = '${now.month}/${now.day}';
  }

  void _onSecond() {
    _refreshClock();
    final total = _frames;
    final jank = _jankFrames;
    final df = total - _lastFrames;
    final dj = jank - _lastJank;
    _lastFrames = total;
    _lastJank = jank;
    if (df > 0) {
      _fps = df.toDouble();
      _jankRate = dj / df;
    }
    if (_chromeVisible && mounted) setState(() {});
  }

  void _onTimings(List<FrameTiming> timings) {
    for (final t in timings) {
      _frames++;
      if (t.totalSpan.inMicroseconds > 32000) _jankFrames++;
    }
  }

  void _toggleChrome() {
    if (_chromeVisible) {
      _hideChrome();
    } else {
      _showChrome();
    }
  }

  void _showChrome() {
    setState(() => _chromeVisible = true);
    _restartHideTimer();
  }

  void _hideChrome() {
    _hideTimer?.cancel();
    if (_chromeVisible) setState(() => _chromeVisible = false);
  }

  /// 控制层上的任何操作都重置 4 秒自动隐藏计时。
  void _keepChrome() {
    if (_chromeVisible) _restartHideTimer();
  }

  void _restartHideTimer() {
    _hideTimer?.cancel();
    if (_userPaused) return; // 暂停时不自动隐藏，方便再次点"继续"
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _chromeVisible = false);
    });
  }

  void _togglePause() {
    setState(() => _userPaused = !_userPaused);
    _syncTicker();
    _restartHideTimer();
  }

  void _switchPreset(DemoPreset p) {
    if (p.id == _preset.id) {
      _keepChrome();
      return;
    }
    setState(() {
      _preset = p;
      _plan = compileSchedule(
        slotIds: kSlotIds,
        photoIds: p.carouselPhotoIds,
      );
      _tickIndex = 0;
      _elapsed.value = Duration.zero;
      _userPaused = false;
    });
    unawaited(_precacheTick(0));
    if (_plan.tickCount > 1) unawaited(_precacheTick(1));
    _syncTicker();
    _restartHideTimer();
  }

  Future<void> _confirmExit() async {
    _keepChrome();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          '退出展示？',
          style: TextStyle(fontSize: 20, color: SColors.text),
        ),
        content: const Text(
          '退出后将关闭屏幕常亮并恢复系统状态栏。',
          style: TextStyle(fontSize: 15, color: Color(0xB3F4EFE4)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text(
              '继续展示',
              style: TextStyle(color: Color(0xB3F4EFE4)),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: SColors.gold,
              foregroundColor: SColors.blank,
            ),
            child: const Text('退出'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.of(context).pop();
  }

  // ---------------------------------------------------------------- 构建

  @override
  Widget build(BuildContext context) {
    final tick = _plan.ticks[_tickIndex];
    final fixedId = _preset.fixedPhotoId;
    final fixedPhoto = fixedId == null ? null : DemoData.byId(fixedId);

    return Scaffold(
      backgroundColor: SColors.bg,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleChrome,
        child: Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: kCanvasW,
              height: kCanvasH,
              child: Stack(
                children: [
                  // 固定主视觉
                  _slot(
                    slotKey: 'main',
                    box: _mainBox,
                    content: fixedPhoto != null
                        ? SlotContent.photo(fixedPhoto.id)
                        : SlotContent.blank(_preset.fixedBlankText),
                    blankFontSize: 56,
                    pill: _pill(
                      icon: Icons.push_pin_outlined,
                      label: '固定主视觉',
                    ),
                    pillLeft: 30,
                    pillTop: 98,
                    caption: fixedPhoto != null && fixedPhoto.caption.isNotEmpty
                        ? _MainCaption(
                            title: fixedPhoto.caption,
                            sub: fixedPhoto.sub,
                          )
                        : null,
                  ),
                  // 轮播 A / B / C
                  _carouselSlot('A', _slotABox, tick['A'], 98),
                  _carouselSlot('B', _slotBBox, tick['B'], 30),
                  _carouselSlot('C', _slotCBox, tick['C'], 30),
                  // 底部字幕栏（常显）
                  _bottomBar(),
                  // 顶部品牌与状态（控制层）
                  _topChrome(),
                  // 演示数据切换 + 性能指标（控制层）
                  if (_chromeVisible) _controlPanel(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _carouselSlot(String slotId, _Box box, String? photoId, double pillTop) {
    final total = _preset.carouselPhotoIds.length;
    final SlotContent content;
    Widget? pill;
    if (photoId != null) {
      content = SlotContent.photo(photoId);
      final idx = _preset.carouselPhotoIds.indexOf(photoId) + 1;
      pill = _pill(
        icon: Icons.sync_rounded,
        label: '轮播 ${_two(idx)} / ${_two(total)}',
      );
    } else {
      content = SlotContent.blank(_preset.blankTextFor(slotId));
    }
    // 留白槽规范（M0 实测调整）：主视觉 56 / 宽槽 A 32 / 窄槽 B、C 30，
    // 窄槽水平内边距收到 12，避免 8 字短句在 282–298 设计 px 槽里把末字挤到下一行。
    final narrow = slotId != 'A';
    return _slot(
      slotKey: 'carousel-$slotId',
      box: box,
      content: content,
      blankFontSize: narrow ? 30 : 32,
      blankHPad: narrow ? 12 : 40,
      pill: pill,
      pillLeft: 29,
      pillTop: pillTop,
    );
  }

  Widget _slot({
    required String slotKey,
    required _Box box,
    required SlotContent content,
    required double blankFontSize,
    double blankHPad = 40,
    Widget? pill,
    double pillLeft = 30,
    double pillTop = 30,
    Widget? caption,
  }) {
    return Positioned(
      left: box.x,
      top: box.y,
      width: box.w,
      height: box.h,
      child: Stack(
        children: [
          Positioned.fill(
            child: SlotTile(
              key: ValueKey(slotKey),
              content: content,
              blankFontSize: blankFontSize,
              blankHPad: blankHPad,
              fadeMs: kFadeMs,
            ),
          ),
          if (pill != null) Positioned(left: pillLeft, top: pillTop, child: pill),
          if (caption != null) Positioned(right: 24, bottom: 22, child: caption),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- 顶部

  Widget _topChrome() {
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !_chromeVisible,
        child: AnimatedOpacity(
          opacity: _chromeVisible ? 1 : 0,
          duration: const Duration(milliseconds: 200),
          child: Stack(
            children: [
              Positioned(left: 42, top: 34, child: _brandRow()),
              Positioned(right: 26, top: 30, child: _statusRow()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _brandRow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: SColors.gold, width: 1.6),
          ),
          child: const Icon(
            Icons.landscape_outlined,
            size: 22,
            color: SColors.gold,
          ),
        ),
        const SizedBox(width: 12),
        Text('定格展映', style: serifStyle(size: 26, height: 1.0)),
        Container(
          width: 1,
          height: 20,
          color: const Color(0x3DF4EFE4),
          margin: const EdgeInsets.symmetric(horizontal: 14),
        ),
        const Text(
          kPlanTitle,
          style: TextStyle(fontSize: 17, color: Color(0xD9F4EFE4), height: 1.0),
        ),
      ],
    );
  }

  Widget _statusRow() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _pill(icon: Icons.wb_sunny_outlined, label: '屏幕常亮'),
        const SizedBox(width: 8),
        _pill(icon: Icons.access_time_rounded, label: _clockText),
        const SizedBox(width: 8),
        _pill(label: _dateText),
      ],
    );
  }

  Widget _pill({IconData? icon, required String label}) {
    return Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: BoxDecoration(
        color: const Color(0x73000000),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0x14FFFFFF)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: SColors.gold),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: const TextStyle(
              fontSize: 15,
              color: Color(0xE6F4EFE4),
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------- 底栏 + 字幕

  Widget _bottomBar() {
    final paused = _userPaused;
    return Positioned(
      left: 20,
      top: 908,
      width: 1560,
      height: 74,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _keepChrome,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0x9E12110F),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: const Color(0x1FFFFFFF)),
              ),
              padding: const EdgeInsets.only(left: 24, right: 14),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: paused ? const Color(0x99F4EFE4) : SColors.gold,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    paused ? '已暂停' : '正在展示',
                    style: TextStyle(
                      fontSize: 16,
                      color: paused ? const Color(0xD9F4EFE4) : SColors.gold,
                      letterSpacing: 0.5,
                      height: 1.0,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 26,
                    color: const Color(0x24FFFFFF),
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  Expanded(
                    child: ClipRect(
                      child: CustomPaint(
                        painter: MarqueePainter(
                          paragraph: _marqueePara,
                          textWidth: _marqueeWidth,
                          gapPx: kMarqueeGap,
                          speedPxPerSec: kMarqueeSpeed,
                          time: _elapsed,
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                  ),
                  if (_chromeVisible) ...[
                    const SizedBox(width: 12),
                    _circleButton(
                      icon: paused
                          ? Icons.play_arrow_rounded
                          : Icons.pause_rounded,
                      onTap: _togglePause,
                    ),
                    const SizedBox(width: 10),
                    _goldButton(
                      icon: Icons.logout_rounded,
                      label: '退出展示',
                      onTap: _confirmExit,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _circleButton({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0x14FFFFFF),
          border: Border.all(color: const Color(0x24FFFFFF)),
        ),
        child: Icon(icon, size: 20, color: SColors.text),
      ),
    );
  }

  Widget _goldButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: SColors.gold,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: SColors.blank),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: SColors.blank,
                height: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- 控制面板

  Widget _controlPanel() {
    final stats =
        '帧率 ${_fps.round()} · 掉帧 ${(_jankRate * 100).toStringAsFixed(1)}% · 已播 ${_fmtElapsed(_elapsed.value)}';
    return Positioned(
      left: 0,
      right: 0,
      top: 842,
      child: Center(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _keepChrome,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: const Color(0xE012110F),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0x29F4EFE4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(width: 8),
                const Text(
                  '演示数据',
                  style: TextStyle(fontSize: 14, color: Color(0x99F4EFE4)),
                ),
                const SizedBox(width: 8),
                for (final p in kDemoPresets) ...[
                  _presetChip(p),
                  const SizedBox(width: 6),
                ],
                Container(
                  width: 1,
                  height: 22,
                  color: const Color(0x33F4EFE4),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                ),
                Text(
                  stats,
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color(0xB3F4EFE4),
                  ),
                ),
                const SizedBox(width: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _presetChip(DemoPreset p) {
    final selected = p.id == _preset.id;
    return GestureDetector(
      onTap: () => _switchPreset(p),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? SColors.gold : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          border: selected ? null : Border.all(color: const Color(0x33F4EFE4)),
        ),
        child: Text(
          p.chipLabel,
          style: TextStyle(
            fontSize: 14,
            color: selected ? SColors.blank : const Color(0xD9F4EFE4),
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            height: 1.0,
          ),
        ),
      ),
    );
  }

  String _two(int v) => v.toString().padLeft(2, '0');

  String _fmtElapsed(Duration d) =>
      '${_two(d.inHours)}:${_two(d.inMinutes % 60)}:${_two(d.inSeconds % 60)}';
}

class _MainCaption extends StatelessWidget {
  const _MainCaption({required this.title, required this.sub});

  final String title;
  final String sub;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          title,
          style: serifStyle(size: 34, height: 1.15).copyWith(
            shadows: const [
              Shadow(
                color: Color(0x99000000),
                blurRadius: 14,
                offset: Offset(0, 2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          sub,
          style: const TextStyle(
            fontSize: 17,
            color: Color(0xD9F4EFE4),
            shadows: [
              Shadow(
                color: Color(0x99000000),
                blurRadius: 10,
                offset: Offset(0, 1),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
