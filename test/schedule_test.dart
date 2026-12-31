import 'package:flutter_test/flutter_test.dart';
import 'package:dingge_zhanying/domain/schedule.dart';

void main() {
  const slots = ['A', 'B', 'C'];

  group('compileSchedule（ADR-004）', () {
    test('M > N：环形偏移，6 张 × 3 槽 = 6 拍，k=0 为 01/02/03', () {
      final plan = compileSchedule(
        slotIds: slots,
        photoIds: ['01', '02', '03', '04', '05', '06'],
      );
      expect(plan.rotates, isTrue);
      expect(plan.tickCount, 6);
      expect(plan.ticks[0], {'A': '01', 'B': '02', 'C': '03'});
      expect(plan.ticks[1], {'A': '02', 'B': '03', 'C': '04'});
      expect(plan.ticks[5], {'A': '06', 'B': '01', 'C': '02'});
      // 每个槽位在一圈内恰好出现每张照片一次
      for (final s in slots) {
        expect(plan.ticks.map((t) => t[s]).toSet(), {
          '01',
          '02',
          '03',
          '04',
          '05',
          '06',
        });
      }
    });

    test('M = N：不轮播，每张照片固定一个槽位', () {
      final plan = compileSchedule(
        slotIds: slots,
        photoIds: ['01', '02', '03'],
      );
      expect(plan.rotates, isFalse);
      expect(plan.tickCount, 1);
      expect(plan.ticks.single, {'A': '01', 'B': '02', 'C': '03'});
    });

    test('M < N：前 M 槽固定，其余为留白槽（null）', () {
      final plan = compileSchedule(
        slotIds: slots,
        photoIds: ['01', '02'],
      );
      expect(plan.rotates, isFalse);
      expect(plan.tickCount, 1);
      expect(plan.ticks.single, {'A': '01', 'B': '02', 'C': null});
    });

    test('M = 0：全部槽位留白', () {
      final plan = compileSchedule(slotIds: slots, photoIds: const []);
      expect(plan.rotates, isFalse);
      expect(plan.tickCount, 1);
      expect(plan.ticks.single, {'A': null, 'B': null, 'C': null});
    });

    test('M 不是 N 的倍数也成立（4 张 × 3 槽 → 4 拍，不错位）', () {
      final plan = compileSchedule(
        slotIds: slots,
        photoIds: ['01', '02', '03', '04'],
      );
      expect(plan.rotates, isTrue);
      expect(plan.tickCount, 4);
      expect(plan.ticks[2], {'A': '03', 'B': '04', 'C': '01'});
      expect(plan.ticks[3], {'A': '04', 'B': '01', 'C': '02'});
    });
  });
}
