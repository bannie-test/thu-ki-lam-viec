import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../core/address.dart';
import '../core/format.dart';
import '../data/store.dart';
import '../models/settings.dart';
import '../models/task.dart';
import 'sounds.dart';

/// What the user did with a reminder: tapped it (or the phone opened the
/// alarm screen by itself), or pressed one of its buttons.
class AlarmEvent {
  final String taskId;
  final DateTime day;

  /// null = opened, 'done' = "Đã xong", 'snooze' = "Nhắc lại sau".
  final String? action;
  final int? notificationId;
  const AlarmEvent(this.taskId, this.day, {this.action, this.notificationId});

  static String payloadOf(Occurrence o) => '${o.task.id}|${dayKey(o.day)}';

  static AlarmEvent? parse(
    String? payload, {
    String? action,
    int? notificationId,
  }) {
    final parts = (payload ?? '').split('|');
    if (parts.length != 2) return null;
    final day = parseDayKey(parts[1]);
    if (day == null) return null;
    return AlarmEvent(
      parts[0],
      day,
      action: action == null || action.isEmpty ? null : action,
      notificationId: notificationId,
    );
  }
}

/// Schedules phone notifications for upcoming tasks.
abstract class Reminders {
  /// Reminders the user tapped or answered, for the app to act on.
  ValueNotifier<AlarmEvent?> get events;
  Future<void> init();
  Future<void> requestPermissions();
  Future<void> rebuild(AppStore store);

  /// Rings now so the user can hear the chosen alarm.
  Future<void> test(AppStore store);

  /// Stops a ringing alarm.
  Future<void> dismiss(int? id);
}

class NoReminders implements Reminders {
  @override
  final events = ValueNotifier<AlarmEvent?>(null);
  int tests = 0;
  @override
  Future<void> init() async {}
  @override
  Future<void> requestPermissions() async {}
  @override
  Future<void> rebuild(AppStore store) async {}
  @override
  Future<void> test(AppStore store) async => tests++;
  @override
  Future<void> dismiss(int? id) async {}
}

class PhoneReminders implements Reminders {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();
  @override
  final events = ValueNotifier<AlarmEvent?>(null);

  /// Android limits pending alarms per app; keep the nearest ones.
  static const maxScheduled = 60;
  static const horizonDays = 45;
  static const testId = 9999;

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  Future<void>? _ready;

  /// Starts the notification plugin once. The app does not wait for this
  /// before drawing its first screen; a slow or stuck plugin start on some
  /// phones must never leave the window black.
  @override
  Future<void> init() =>
      _ready ??= _init().timeout(const Duration(seconds: 10));

  /// Waits (at most once) for [init]; errors are ignored so reminders can
  /// still be attempted.
  Future<void> _whenReady() => init().catchError((Object e) {
    debugPrint('Không khởi tạo được thông báo: $e');
  });

  Future<void> _init() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));
    await _plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_reminder'),
      ),
      onDidReceiveNotificationResponse: (r) => events.value = AlarmEvent.parse(
        r.payload,
        action: r.actionId,
        notificationId: r.id,
      ),
    );
    // Channel from the first version, which had no custom sound.
    await _android?.deleteNotificationChannel('viec_can_lam_v2');
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final r = launch?.notificationResponse;
    if (launch?.didNotificationLaunchApp == true && r != null) {
      events.value = AlarmEvent.parse(
        r.payload,
        action: r.actionId,
        notificationId: r.id,
      );
    }
  }

  @override
  Future<void> requestPermissions() async {
    await _whenReady();
    await _android?.requestNotificationsPermission();
    await _android?.requestExactAlarmsPermission();
    await _android?.requestFullScreenIntentPermission();
  }

  /// Serialised so quick successive edits cannot interleave.
  @override
  Future<void> rebuild(AppStore store) {
    _queue = _queue
        .then((_) => _whenReady())
        .then((_) => _rebuild(store))
        .catchError((Object _) {});
    return _queue;
  }

  static List<(DateTime, Occurrence)> plan(AppStore store, DateTime now) {
    final items = <(DateTime, Occurrence)>[];
    for (var i = 0; i <= horizonDays; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      for (final o in store.on(day)) {
        final t = o.task;
        if (t.remindBefore < 0 || o.done) continue;
        final at = t.momentOn(day).subtract(Duration(minutes: t.remindBefore));
        if (at.isAfter(now)) items.add((at, o));
      }
    }
    for (final e in store.snoozes.entries) {
      final ev = AlarmEvent.parse(e.key);
      final t = ev == null ? null : store.taskById(ev.taskId);
      if (t == null || !e.value.isAfter(now) || t.isDoneOn(ev!.day)) continue;
      items.add((e.value, Occurrence(t, ev.day)));
    }
    items.sort((a, b) => a.$1.compareTo(b.$1));
    return items.take(maxScheduled).toList();
  }

  /// Notification title and body, addressed the way the user chose,
  /// e.g. "Bà ơi, đến giờ rồi ạ · Hôm nay lúc 07:00 · Sức khỏe".
  static (String, String) reminderText(
    Occurrence o,
    DateTime at,
    Address a,
    String categoryName,
  ) {
    final t = o.task;
    final lead = t.time == null
        ? (sameDay(o.day, at) ? 'hôm nay có việc này' : 'sắp có việc này')
        : (t.momentOn(o.day).isAfter(at.add(const Duration(minutes: 1)))
              ? 'sắp đến giờ rồi'
              : 'đến giờ rồi');
    final opening = a.call.isEmpty
        ? '${lead[0].toUpperCase()}${lead.substring(1)}'
        : '${a.call}$lead';
    final when = t.time == null
        ? relativeDay(o.day, at)
        : '${relativeDay(o.day, at)} lúc ${clock(t.time!)}';
    final title = '${t.important ? '⭐ ' : ''}${t.title}';
    final body =
        '$opening${a.a} · $when · $categoryName${t.note.isEmpty ? '' : '\n${t.note}'}';
    return (title, body);
  }

  /// Android notification channel for the chosen sound and style. A channel's
  /// sound cannot change once created, so each combination has its own id.
  static String channelId(AppSettings s) =>
      '${s.alarmStyle ? 'bao_thuc' : 'nhac'}_${alarmSoundById(s.alarmSound).id}';

  static NotificationDetails details(AppSettings s) {
    final sound = alarmSoundById(s.alarmSound);
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId(s),
        s.alarmStyle
            ? 'Báo thức nhắc việc · ${sound.name}'
            : 'Nhắc việc · ${sound.name}',
        channelDescription: 'Nhắc các việc đã ghi trong Sổ việc',
        importance: Importance.max,
        priority: Priority.max,
        sound: sound.fromPhone
            ? UriAndroidNotificationSound(sound.uri!)
            : RawResourceAndroidNotificationSound(sound.id),
        playSound: true,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 600, 400, 600, 400, 600]),
        category: s.alarmStyle
            ? AndroidNotificationCategory.alarm
            : AndroidNotificationCategory.reminder,
        audioAttributesUsage: s.alarmStyle
            ? AudioAttributesUsage.alarm
            : AudioAttributesUsage.notification,
        fullScreenIntent: s.alarmStyle,
        visibility: NotificationVisibility.public,
        ongoing: s.alarmStyle,
        autoCancel: true,
        // FLAG_INSISTENT: repeat the sound until the user responds.
        additionalFlags: s.alarmStyle ? Int32List.fromList([4]) : null,
        actions: [
          const AndroidNotificationAction(
            'done',
            'Đã xong',
            showsUserInterface: true,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            'snooze',
            'Nhắc lại sau ${s.snoozeMinutes} phút',
            showsUserInterface: true,
            cancelNotification: true,
          ),
        ],
      ),
    );
  }

  Future<void> _rebuild(AppStore store) async {
    // Only pending ones: an alarm that is ringing right now keeps ringing.
    await _plugin.cancelAllPendingNotifications();
    if (!store.settings.notifications) return;
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    final details = PhoneReminders.details(store.settings);
    var id = 1;
    final address = store.settings.address;
    for (final (at, o) in plan(store, DateTime.now())) {
      final (title, body) = reminderText(
        o,
        at,
        address,
        store.category(o.task.categoryId).name,
      );
      await _plugin.zonedSchedule(
        id++,
        title,
        body,
        tz.TZDateTime.from(at, tz.local),
        details,
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: AlarmEvent.payloadOf(o),
      );
    }
  }

  @override
  Future<void> test(AppStore store) async {
    await _whenReady();
    final a = store.settings.address;
    await _plugin.show(
      testId,
      'Thử chuông nhắc việc',
      '${a.call.isEmpty ? 'Đây' : '${a.call}đây'} là tiếng ${alarmSoundById(store.settings.alarmSound).name.toLowerCase()}${a.a}',
      details(store.settings),
    );
  }

  @override
  Future<void> dismiss(int? id) async {
    if (id == null) return;
    await _whenReady();
    await _plugin.cancel(id);
  }
}
