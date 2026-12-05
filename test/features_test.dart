import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nhac_viec/core/almanac.dart';
import 'package:nhac_viec/core/format.dart';
import 'package:nhac_viec/core/lunar.dart';
import 'package:nhac_viec/data/store.dart';
import 'package:nhac_viec/models/settings.dart';
import 'package:nhac_viec/models/task.dart';
import 'package:nhac_viec/services/notifications.dart';
import 'package:nhac_viec/services/sounds.dart';
import 'package:nhac_viec/ui/paper_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

List<DateTime> daysWhere(Task t, DateTime from, int count) => [
  for (var i = 0; i < count; i++)
    if (t.occursOn(DateTime(from.year, from.month, from.day + i)))
      DateTime(from.year, from.month, from.day + i),
];

void main() {
  group('Lặp lại tùy chỉnh', () {
    final start = DateTime(2026, 12, 1); // Thứ Ba

    test('Cứ 2 ngày một lần', () {
      final t = Task(
        id: '1',
        title: 'x',
        date: start,
        repeat: Repeat.daily,
        interval: 2,
      );
      expect(daysWhere(t, start, 7).map((d) => d.day), [1, 3, 5, 7]);
      expect(t.repeatText, 'Cứ 2 ngày một lần');
      expect(t.isSimpleRepeat, isFalse);
    });

    test('Thứ 2, 4, 6 cứ 2 tuần một lần', () {
      final t = Task(
        id: '1',
        title: 'x',
        date: start,
        repeat: Repeat.weekly,
        interval: 2,
        weekdays: {1, 3, 5},
      );
      // Week of 30/11 counts as week 0: 2/12 (T4), 4/12 (T6); the next
      // week is skipped; then 14/12, 16/12, 18/12.
      expect(daysWhere(t, start, 21).map((d) => d.day), [2, 4, 14, 16, 18]);
      expect(t.repeatText, 'Thứ 2, thứ 4, thứ 6 cứ 2 tuần một lần');
      final plain = Task(
        id: '2',
        title: 'x',
        date: start,
        repeat: Repeat.weekly,
        weekdays: {6, 7},
      );
      expect(plain.repeatText, 'Thứ 7, Chủ nhật hằng tuần');
    });

    test('Cứ 3 tháng, cứ 2 năm', () {
      final t = Task(
        id: '1',
        title: 'x',
        date: DateTime(2026, 1, 31),
        repeat: Repeat.monthly,
        interval: 3,
      );
      expect(t.occursOn(DateTime(2026, 4, 30)), isTrue);
      expect(t.occursOn(DateTime(2026, 2, 28)), isFalse);
      expect(t.occursOn(DateTime(2026, 7, 31)), isTrue);
      final y = Task(
        id: '2',
        title: 'x',
        date: DateTime(2026, 3, 8),
        repeat: Repeat.yearly,
        interval: 2,
      );
      expect(y.occursOn(DateTime(2027, 3, 8)), isFalse);
      expect(y.occursOn(DateTime(2028, 3, 8)), isTrue);
    });

    test('Rằm cứ 2 tháng âm, kể cả tháng nhuận', () {
      // 2023 có tháng 2 nhuận. Rằm tháng Giêng 2023 là 5/2/2023.
      final t = Task(
        id: '1',
        title: 'x',
        date: DateTime(2023, 2, 5),
        repeat: Repeat.lunarMonthly,
        interval: 2,
      );
      final fulls = [
        for (var m = 0; m < 6; m++)
          DateTime(2023, 2, 5).add(Duration(days: (m * 29.530589).round())),
      ];
      final hits = [
        for (final f in fulls)
          for (var d = -2; d <= 2; d++)
            if (t.occursOn(f.add(Duration(days: d))))
              LunarDate.fromSolar(f.add(Duration(days: d))),
      ];
      expect(hits.map((l) => (l.day, l.month, l.leap)), [
        (15, 1, false),
        (15, 2, true), // Giêng → 2 → 2 nhuận: two lunar months later
        (15, 4, false),
      ]);
    });

    test('Nhắc tùy chỉnh và lưu JSON', () {
      expect(remindLabel(0), 'Đúng giờ');
      expect(remindLabel(150), 'Trước 2 giờ 30 phút');
      expect(remindLabel(2880), 'Trước 2 ngày');
      final t = Task(
        id: '1',
        title: 'x',
        date: start,
        repeat: Repeat.weekly,
        interval: 3,
        weekdays: {2, 7},
        remindBefore: 150,
      );
      final back = Task.fromJson(t.toJson());
      expect((back.interval, back.remindBefore), (3, 150));
      expect(back.weekdays, {2, 7});
      // Data from the previous version has no interval.
      final old = Task.fromJson({
        'id': '2',
        'title': 'cũ',
        'date': '2026-12-01',
        'repeat': 'daily',
      });
      expect((old.interval, old.isSimpleRepeat), (1, true));
      expect(old.weekdays, isEmpty);
    });
  });

  group('Xem ngày', () {
    test('Can chi ngày, tháng, năm', () {
      final a = DayAlmanac.of(DateTime(2000, 1, 1));
      expect((a.dayCC.name, a.yearCC.name), ('Mậu Ngọ', 'Kỷ Mão'));
      final tet = DayAlmanac.of(DateTime(2024, 2, 10)); // Mùng 1 Tết Giáp Thìn
      expect(
        (tet.dayCC.name, tet.monthCC.name, tet.yearCC.name),
        ('Giáp Thìn', 'Bính Dần', 'Giáp Thìn'),
      );
      expect(tet.tietKhi, 'Lập xuân');
      expect((tet.god.name, tet.hoangDao), ('Kim Quỹ', true));
      final tet25 = DayAlmanac.of(DateTime(2025, 1, 29));
      expect((tet25.dayCC.name, tet25.monthCC.name), ('Mậu Tuất', 'Mậu Dần'));
      expect(tet25.god.name, 'Tư Mệnh');
    });

    test('Giờ hoàng đạo theo bảng truyền thống', () {
      List<String> hours(DateTime d) =>
          DayAlmanac.of(d).goodHours.map((h) => chi[h.chiIndex]).toList();
      // Ngày Ngọ: Tý, Sửu, Mão, Ngọ, Thân, Dậu.
      expect(hours(DateTime(2000, 1, 1)), [
        'Tý',
        'Sửu',
        'Mão',
        'Ngọ',
        'Thân',
        'Dậu',
      ]);
      // Ngày Thìn: Dần, Thìn, Tỵ, Thân, Dậu, Hợi.
      expect(hours(DateTime(2024, 2, 10)), [
        'Dần',
        'Thìn',
        'Tỵ',
        'Thân',
        'Dậu',
        'Hợi',
      ]);
      final h = DayAlmanac.of(DateTime(2024, 2, 10)).goodHours.first;
      expect((h.range, h.canChi.name), ('3h–5h', 'Bính Dần'));
    });

    test('Trực Kiến khi chi ngày trùng chi tháng tiết khí', () {
      // 3/12/2026: ngày Tân Hợi, sau Lập đông (tháng Hợi).
      final a = DayAlmanac.of(DateTime(2026, 12, 3));
      expect((a.dayCC.name, a.truc.name), ('Tân Hợi', 'Kiến'));
      final next = DayAlmanac.of(DateTime(2026, 12, 4));
      expect(next.truc.name, 'Trừ');
    });

    test('Ngày hợp tuổi', () {
      // Ngày Ngọ: tuổi Tý xung, tuổi Dần tam hợp, tuổi Mùi lục hợp, tuổi Sửu hại.
      final a = DayAlmanac.of(DateTime(2000, 1, 1));
      expect(a.clashChi, chi.indexOf('Tý'));
      expect(a.forBirthYear(1960).rating, Rating.bad); // Canh Tý
      expect(a.forBirthYear(1962).rating, Rating.good); // Nhâm Dần
      expect(a.forBirthYear(1967).rating, Rating.good); // Đinh Mùi
      expect(a.forBirthYear(1961).rating, Rating.bad); // Tân Sửu
      expect(a.forBirthYear(1963).rating, Rating.fair); // Quý Mão
      expect(a.forBirthYear(1960).text, contains('xung'));
    });

    test('Tờ lịch: trăng ngày Rằm, cảnh thay đổi theo ngày', () {
      final full = DateTime(2026, 2, 17).add(const Duration(days: 14));
      expect(LunarDate.fromSolar(full).isFull, isTrue);
      expect(
        PaperCalendar.sceneFor(full, LunarDate.fromSolar(full)),
        CalendarScene.moon,
      );
      final scenes = {
        for (var i = 2; i < 12; i++)
          PaperCalendar.sceneFor(
            DateTime(2026, 3, i),
            LunarDate.fromSolar(DateTime(2026, 3, i)),
          ),
      };
      expect(scenes.length, greaterThanOrEqualTo(5));
    });
  });

  group('Nhắc như báo thức', () {
    Future<AppStore> store() async {
      SharedPreferences.setMockInitialValues({});
      return AppStore(await SharedPreferences.getInstance());
    }

    test('Tiếng chuông có sẵn và chuông của máy, mỗi kiểu một kênh', () {
      expect(alarmSounds.map((s) => s.id), [
        'chuong_gio',
        'dan_tranh',
        'chuong_ngan',
        'may_bao_thuc',
        'may_nhac_chuong',
        'may_thong_bao',
      ]);
      expect(alarmSoundById('khong-co').id, 'chuong_gio');
      // New installs ring with the phone's own alarm sound.
      final s = AppSettings();
      expect(s.alarmSound, 'may_bao_thuc');
      expect(PhoneReminders.channelId(s), 'bao_thuc_may_bao_thuc');
      final phone = PhoneReminders.details(s).android!.sound;
      expect(phone, isA<UriAndroidNotificationSound>());
      expect(phone!.sound, 'content://settings/system/alarm_alert');
      s.alarmSound = 'chuong_gio';
      expect(
        PhoneReminders.details(s).android!.sound,
        isA<RawResourceAndroidNotificationSound>(),
      );
      s
        ..alarmStyle = false
        ..alarmSound = 'dan_tranh';
      expect(PhoneReminders.channelId(s), 'nhac_dan_tranh');
      final back = AppSettings.fromJson(
        (s
              ..birthYear = 1961
              ..snoozeMinutes = 15)
            .toJson(),
      );
      expect(
        (back.alarmSound, back.alarmStyle, back.snoozeMinutes, back.birthYear),
        ('dan_tranh', false, 15, 1961),
      );
    });

    test('Nhắc lại sau: được lên lịch, xong việc thì bỏ', () async {
      final st = await store();
      final now = DateTime.now();
      final t = Task(
        id: 't',
        title: 'Uống thuốc',
        date: now,
        time: 0,
        remindBefore: -1,
      );
      await st.upsertTask(t);
      expect(PhoneReminders.plan(st, now), isEmpty);
      final at = now.add(const Duration(minutes: 10));
      await st.snooze(t, now, at);
      final plan = PhoneReminders.plan(st, now);
      expect(plan.single.$1, at);
      expect(AlarmEvent.payloadOf(plan.single.$2), 't|${dayKey(now)}');
      final again = AppStore(st.prefs);
      expect(again.snoozes.values.single, at);
      await st.setDone(t, now, true);
      expect(PhoneReminders.plan(st, now), isEmpty);
    });

    test('Đọc nội dung thông báo được bấm', () {
      final e = AlarmEvent.parse(
        'abc|2026-12-03',
        action: 'snooze',
        notificationId: 4,
      )!;
      expect(
        (e.taskId, e.day, e.action, e.notificationId),
        ('abc', DateTime(2026, 12, 3), 'snooze', 4),
      );
      expect(AlarmEvent.parse('abc|2026-12-03', action: '')!.action, isNull);
      expect(AlarmEvent.parse(null), isNull);
      expect(AlarmEvent.parse('rác'), isNull);
    });
  });

  group('Sắp tới', () {
    test('Việc hằng ngày chỉ ghi một lần', () async {
      SharedPreferences.setMockInitialValues({});
      final st = AppStore(await SharedPreferences.getInstance());
      final today = DateTime(2026, 12, 3);
      await st.addTasks([
        Task(id: 'a', title: 'Uống thuốc', date: today, repeat: Repeat.daily),
        Task(
          id: 'b',
          title: 'Đi bộ',
          date: today.add(const Duration(days: 2)),
          repeat: Repeat.daily,
        ),
        Task(
          id: 'c',
          title: 'Khám mắt',
          date: today.add(const Duration(days: 3)),
        ),
      ]);
      expect(st.upcoming(today).length, 7 + 6 + 1);
      final once = st.upcoming(today, once: true);
      expect(once.map((o) => (o.task.id, o.day.day)), [('b', 5), ('c', 6)]);
    });
  });
}
