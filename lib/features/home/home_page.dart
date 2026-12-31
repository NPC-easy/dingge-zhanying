import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../domain/demo_data.dart';
import '../showcase/showcase_page.dart';

/// M0 演示入口：选择演示数据 → 进入展示态。
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _index = 0;

  void _start() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ShowcasePage(preset: kDemoPresets[_index]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final narrow = width < 600;
    final pad = narrow ? 20.0 : 40.0;
    return Scaffold(
      backgroundColor: SColors.bg,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(horizontal: pad, vertical: 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: SColors.gold, width: 1.6),
                        ),
                        child: const Icon(
                          Icons.landscape_outlined,
                          size: 20,
                          color: SColors.gold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('定格展映', style: serifStyle(size: 24, height: 1.0)),
                      const SizedBox(width: 12),
                      const _Tag('M0 · 展示引擎原型'),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '离线照片展示 · 引擎原型',
                    style: TextStyle(
                      fontSize: narrow ? 26 : 32,
                      fontWeight: FontWeight.w600,
                      color: SColors.text,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    '固定主视觉 + 3 槽轮播 · 3 秒/拍 · 1.2 秒淡入 · 60 px/s 无缝字幕 · 留白槽文字 · 屏幕常亮 / 沉浸 / 后台续播',
                    style: TextStyle(
                      fontSize: 15,
                      color: Color(0xA6F4EFE4),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 24),
                  for (var i = 0; i < kDemoPresets.length; i++) ...[
                    _PresetCard(
                      preset: kDemoPresets[i],
                      selected: i == _index,
                      onTap: () => setState(() => _index = i),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: FilledButton(
                      onPressed: _start,
                      style: FilledButton.styleFrom(
                        backgroundColor: SColors.gold,
                        foregroundColor: SColors.blank,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_arrow_rounded, size: 24),
                          SizedBox(width: 6),
                          Text(
                            '开始展示',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    '进入展示后：轻触屏幕唤出控制栏，4 秒无操作自动隐藏；控制栏里可切换演示数据、暂停 / 继续、退出（二次确认）。'
                    '展示态保持亮屏并隐藏系统栏；切到后台自动暂停并释放常亮，回前台从暂停点续播、不重置相位。',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0x80F4EFE4),
                      height: 1.6,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0x26E8C268),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          color: SColors.gold,
          height: 1.0,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _PresetCard extends StatelessWidget {
  const _PresetCard({
    required this.preset,
    required this.selected,
    required this.onTap,
  });

  final DemoPreset preset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF1C1915) : SColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? SColors.gold : const Color(0x1FF4EFE4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? SColors.gold : const Color(0x66F4EFE4),
                  width: 1.5,
                ),
              ),
              alignment: Alignment.center,
              child: selected
                  ? Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: SColors.gold,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    preset.title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: SColors.text,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    preset.desc,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xA6F4EFE4),
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
