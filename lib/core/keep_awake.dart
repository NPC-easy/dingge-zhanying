import 'package:flutter/services.dart';

/// 屏幕常亮：Android `FLAG_KEEP_SCREEN_ON`；iOS `isIdleTimerDisabled`（M4 补 Swift 侧）。
///
/// 约束（见方案 3.4 / 3.6）：只在展示态持有；退出展示、切后台立即释放；
/// 不使用 PowerManager.WakeLock（要权限且易泄漏）。
abstract final class KeepAwake {
  static const _channel = MethodChannel('dingge/keep_awake');

  static Future<void> set(bool on) async {
    try {
      await _channel.invokeMethod<bool>('set', on);
    } on MissingPluginException {
      // 单元测试 / 非移动端无原生实现，忽略
    } catch (_) {
      // 原生异常不阻塞展示
    }
  }

  /// 供诊断页 / 验收使用：当前窗口是否真的持有常亮标记。
  static Future<bool> isSet() async {
    try {
      return await _channel.invokeMethod<bool>('isSet') ?? false;
    } catch (_) {
      return false;
    }
  }
}
