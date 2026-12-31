/// 调度表（ADR-004）。
class SchedulePlan {
  SchedulePlan({required this.ticks, required this.rotates});

  /// 每一"拍"（持续 3 秒）各槽位显示的照片 id；`null` 表示留白槽。
  final List<Map<String, String?>> ticks;

  /// 是否轮播（只有 M > N 才为 true）。
  final bool rotates;

  int get tickCount => ticks.length;
}

/// 调度表编译器（ADR-004，唯一真源）。
///
/// - M > N：环形偏移，slotIds[j] 在第 k 拍显示 photoIds[(k + j) % M]，M 拍一圈；
///   6 张 × 3 槽 → 6 拍 × 3s = 18s，k=0 为 A→01、B→02、C→03（与设计稿一致）。
/// - M == N：不轮播，slotIds[j] 固定 photoIds[j]。
/// - M < N：前 M 个槽位固定放照片，其余 N−M 个槽位为留白槽（null），不轮播。
/// - M == 0：全部槽位留白（null）。
SchedulePlan compileSchedule({
  required List<String> slotIds,
  required List<String> photoIds,
}) {
  final n = slotIds.length;
  final m = photoIds.length;
  if (n == 0) {
    return SchedulePlan(ticks: const [], rotates: false);
  }
  if (m == 0) {
    return SchedulePlan(
      ticks: [
        {for (final s in slotIds) s: null},
      ],
      rotates: false,
    );
  }
  if (m <= n) {
    final tick = <String, String?>{};
    for (var j = 0; j < n; j++) {
      tick[slotIds[j]] = j < m ? photoIds[j] : null;
    }
    return SchedulePlan(ticks: [tick], rotates: false);
  }
  final ticks = List<Map<String, String?>>.generate(m, (k) {
    final tick = <String, String?>{};
    for (var j = 0; j < n; j++) {
      tick[slotIds[j]] = photoIds[(k + j) % m];
    }
    return tick;
  });
  return SchedulePlan(ticks: ticks, rotates: true);
}
