import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:nhac_viec/app.dart';
import 'package:nhac_viec/data/store.dart';
import 'package:nhac_viec/models/task.dart';
import 'package:nhac_viec/services/ai_service.dart';
import 'package:nhac_viec/services/notifications.dart';
import 'package:nhac_viec/services/sounds.dart';
import 'package:nhac_viec/services/speech.dart';
import 'package:nhac_viec/ui/alarm_page.dart';
import 'package:nhac_viec/ui/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'services_test.dart' show MemoryVault;

Future<AppStore> pumpApp(
  WidgetTester tester, {
  bool onboarded = true,
  Reminders? reminders,
  SoundPreview? sounds,
}) async {
  SharedPreferences.setMockInitialValues({});
  final store = AppStore(await SharedPreferences.getInstance());
  store.onboarded = onboarded;
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    SoViecApp(
      store: store,
      reminders: reminders ?? NoReminders(),
      sounds: sounds,
      ai: AiService(
        vault: MemoryVault(),
        client: MockClient((_) async => throw StateError('offline')),
      ),
      voice: NoVoice(),
    ),
  );
  await tester.pumpAndSettle();
  return store;
}

/// Scrolls the visible list until [f] is built and visible, then taps it.
Future<void> tapIn(WidgetTester tester, Finder f) async {
  if (f.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      f,
      250,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
  }
  await tester.ensureVisible(f.first);
  await tester.pumpAndSettle();
  await tester.tap(f.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Lần đầu mở: hỏi cách xưng hô rồi chào', (tester) async {
    final store = await pumpApp(tester, onboarded: false);
    expect(find.text('Chào mừng đến Sổ việc'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Bà Lan');
    await tapIn(tester, find.textContaining('Cháu (gọi ông bà'));
    // Live example in the dialog.
    expect(find.textContaining('Bà Lan ơi, cháu nhắc Bà Lan'), findsOneWidget);
    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(store.onboarded, isTrue);
    expect(
      (store.settings.name, store.settings.selfPronoun),
      ('Bà Lan', 'cháu'),
    );
    expect(find.textContaining('Bà Lan!'), findsOneWidget);
    expect(find.text('Việc của Bà Lan'), findsOneWidget);
  });

  testWidgets('Không đặt tên thì chào trung tính, đổi được trong Cài đặt', (
    tester,
  ) async {
    final store = await pumpApp(tester, onboarded: false);
    await tester.tap(find.text('Bắt đầu'));
    await tester.pumpAndSettle();
    expect(store.settings.name, '');
    expect(find.text('Sổ việc'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^Chào buổi \S+!$')), findsOneWidget);

    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('Ứng dụng gọi bạn là'));
    await tester.enterText(find.byType(TextField), 'anh Tuấn');
    await tapIn(tester, find.textContaining('Em (gọi anh chị'));
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(
      (store.settings.name, store.settings.selfPronoun),
      ('anh Tuấn', 'em'),
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.textContaining(', Anh Tuấn!'), findsOneWidget);
  });

  testWidgets('Nhờ trợ lý tạo việc rồi đánh dấu xong', (tester) async {
    final store = await pumpApp(tester);
    await tapIn(tester, find.text('Nhờ trợ lý ghi việc'));
    await tester.enterText(
      find.byType(TextField),
      'Hôm nay 11 giờ tối uống thuốc huyết áp',
    );
    await tester.tap(find.text('Tạo việc'));
    await tester.pumpAndSettle();
    expect(find.text('Uống thuốc huyết áp'), findsOneWidget);
    await tapIn(tester, find.text('Lưu 1 việc'));
    await tester.pumpAndSettle();
    expect(store.tasks.single.categoryId, 'suc-khoe');

    // Task shows on today's list; tick it.
    final now = DateTime.now();
    if (store.tasks.single.occursOn(now)) {
      await tapIn(tester, find.byType(DoneButton));
      await tester.pumpAndSettle();
      expect(store.tasks.single.isDoneOn(now), isTrue);
    }
  });

  testWidgets('Thêm việc bằng tay', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('Thêm việc'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).first,
      'Đi ăn cỗ nhà bác Hai',
    );
    await tapIn(tester, find.text('Hẹn & gặp gỡ'));
    await tapIn(tester, find.text('Mỗi tuần'));
    await tester.tap(find.text('Lưu việc'));
    await tester.pumpAndSettle();
    final t = store.tasks.single;
    expect(
      (t.title, t.categoryId, t.repeat),
      ('Đi ăn cỗ nhà bác Hai', 'hen-gap', Repeat.weekly),
    );
    await tester.scrollUntilVisible(
      find.text('Đi ăn cỗ nhà bác Hai'),
      250,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    expect(find.text('Đi ăn cỗ nhà bác Hai'), findsWidgets);
  });

  testWidgets('Lịch âm dương, nhóm việc và đổi giao diện', (tester) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('Lịch'));
    await tester.pumpAndSettle();
    expect(find.text('Dương lịch'), findsOneWidget);
    await tester.tap(find.text('Âm lịch'));
    await tester.pumpAndSettle();
    // Lunar mode shows only the lunar calendar.
    expect(find.textContaining('Dương lịch:'), findsNothing);
    expect(
      find.textContaining(RegExp(r'^Năm .+ · tháng (đủ|thiếu)')),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.textContaining('Giờ hoàng đạo'),
      250,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey('calendar-list')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Xem ngày tốt xấu'), findsOneWidget);
    await tapIn(tester, find.byTooltip('Tháng sau'));

    await tester.tap(find.text('Nhóm việc').last);
    await tester.pumpAndSettle();
    expect(find.text('Giỗ, lễ & chùa'), findsOneWidget);

    final before = Theme.of(
      tester.element(find.text('Giỗ, lễ & chùa')),
    ).colorScheme.primary;
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('Trà xanh'));
    await tester.pumpAndSettle();
    expect(store.settings.preset, 'tra');
    final after = Theme.of(
      tester.element(find.text('Trà xanh')),
    ).colorScheme.primary;
    expect(after, isNot(before));
    await tapIn(tester, find.text('Tối'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Cài đặt'))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('Chọn giờ bằng bánh xe, lặp lại và nhắc tùy chỉnh', (
    tester,
  ) async {
    final store = await pumpApp(tester);
    await tester.tap(find.text('Thêm việc'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Tập dưỡng sinh');

    // Time: wheel sheet fits on screen and has quick picks.
    await tapIn(tester, find.text('Giờ khác…'));
    expect(find.text('Chọn giờ'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('15:00'));
    await tester.pumpAndSettle();
    expect(find.text('15:00 chiều'), findsOneWidget);
    // Minutes go one by one: 15:00 → 15:07.
    await tester.drag(
      find.byType(CupertinoPicker).last,
      const Offset(0, -48.0 * 7),
    );
    await tester.pumpAndSettle();
    expect(find.text('15:07 chiều'), findsOneWidget);
    await tester.tap(find.text('Chọn'));
    await tester.pumpAndSettle();
    expect(find.text('Giờ khác: 15:07'), findsOneWidget);

    // Repeat: Mon/Wed/Fri every 2 weeks.
    await tapIn(tester, find.text('Tùy chỉnh…').first);
    await tester.tap(find.text('tuần'));
    await tester.pumpAndSettle();
    await tapIn(tester, find.byTooltip('Thêm'));
    // Today's weekday starts selected, so only tap the ones still off.
    for (final d in ['T2', 'T4', 'T6']) {
      final chip = find.ancestor(
        of: find.text(d),
        matching: find.byType(FilterChip),
      );
      if (!tester.widget<FilterChip>(chip).selected) await tapIn(tester, chip);
    }
    await tester.tap(find.text('Chọn'));
    await tester.pumpAndSettle();

    // Reminder: 2 hours before.
    await tapIn(tester, find.text('Tùy chỉnh…').last);
    await tester.tap(find.text('giờ'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Thêm'));
    await tester.pumpAndSettle();
    expect(find.text('Trước 2 giờ'), findsOneWidget);
    await tester.tap(find.text('Chọn'));
    await tester.pumpAndSettle();
    expect(find.text('Tùy chỉnh: trước 2 giờ'), findsOneWidget);

    await tester.tap(find.text('Lưu việc'));
    await tester.pumpAndSettle();
    final t = store.tasks.single;
    expect(
      (t.time, t.repeat, t.interval, t.remindBefore),
      (907, Repeat.weekly, 2, 120),
    );
    expect(t.weekdays, containsAll([1, 3, 5]));
  });

  testWidgets('Chọn tiếng chuông, nghe thử và thử báo thức', (tester) async {
    final reminders = NoReminders();
    final sounds = NoSoundPreview();
    final store = await pumpApp(tester, reminders: reminders, sounds: sounds);
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tapIn(tester, find.text('Đàn tranh'));
    expect(store.settings.alarmSound, 'dan_tranh');
    expect(sounds.playing?.id, 'dan_tranh');
    await tapIn(tester, find.byTooltip('Nghe thử Chuông ngân'));
    expect(sounds.playing?.id, 'chuong_ngan');
    expect(store.settings.alarmSound, 'dan_tranh');
    // Phone sounds ring as a real notification instead of in the app.
    await tapIn(tester, find.byTooltip('Nghe thử Chuông báo thức của máy'));
    expect(store.settings.alarmSound, 'may_bao_thuc');
    expect(reminders.tests, 1);
    expect(sounds.playing?.id, isNot('may_bao_thuc'));
    await tapIn(tester, find.text('15 phút'));
    expect(store.settings.snoozeMinutes, 15);
    await tapIn(tester, find.text('Thử chuông trên điện thoại'));
    expect(reminders.tests, 2);
    await tapIn(tester, find.text('Kêu như báo thức'));
    expect(store.settings.alarmStyle, isFalse);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(sounds.playing, isNull);
  });

  testWidgets('Bấm thông báo mở màn hình báo thức, nhắc lại sau', (
    tester,
  ) async {
    final reminders = NoReminders();
    final store = await pumpApp(tester, reminders: reminders);
    final today = DateTime.now();
    final t = Task(id: 'thuoc', title: 'Uống thuốc', date: today, time: 0);
    await store.upsertTask(t);

    reminders.events.value = AlarmEvent('thuoc', today, notificationId: 3);
    await tester.pumpAndSettle();
    expect(find.byType(AlarmPage), findsOneWidget);
    expect(find.text('Uống thuốc'), findsOneWidget);
    await tester.tap(find.text('Nhắc lại sau 10 phút'));
    await tester.pumpAndSettle();
    expect(find.byType(AlarmPage), findsNothing);
    expect(store.snoozes.keys.single, startsWith('thuoc|'));

    // "Đã xong" pressed straight on the notification.
    reminders.events.value = AlarmEvent('thuoc', today, action: 'done');
    await tester.pumpAndSettle();
    expect(store.tasks.single.isDoneOn(today), isTrue);
    expect(store.snoozes, isEmpty);
    expect(find.byType(AlarmPage), findsNothing);
  });

  testWidgets('Việc hằng ngày chỉ hiện một lần, tờ lịch có hình nền', (
    tester,
  ) async {
    final store = await pumpApp(tester);
    await store.upsertTask(
      Task(
        id: 'a',
        title: 'Uống thuốc mỗi ngày',
        date: DateTime.now(),
        repeat: Repeat.daily,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(CustomPaint), findsWidgets);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w.key is ValueKey<String> &&
            (w.key! as ValueKey<String>).value.startsWith('scene-'),
      ),
      findsOneWidget,
    );
    final list = find.byType(Scrollable).hitTestable().first;
    await tester.scrollUntilVisible(
      find.text('Hôm nay'),
      250,
      scrollable: list,
    );
    await tester.drag(list, const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Sắp tới'), findsNothing);
    expect(find.text('Uống thuốc mỗi ngày'), findsOneWidget);
  });
}
