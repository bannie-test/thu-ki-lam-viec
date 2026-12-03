import '../core/format.dart';
import '../core/lunar.dart';

enum Repeat {
  none('Không lặp lại'),
  daily('Mỗi ngày'),
  weekly('Mỗi tuần'),
  monthly('Mỗi tháng (dương)'),
  yearly('Mỗi năm (dương)'),
  lunarMonthly('Mỗi tháng (âm lịch)'),
  lunarYearly('Mỗi năm (âm lịch)');

  final String label;
  const Repeat(this.label);

  bool get isLunar => this == lunarMonthly || this == lunarYearly;

  static Repeat parse(String? s) =>
      Repeat.values.firstWhere((r) => r.name == s, orElse: () => Repeat.none);
}

/// Reminder offsets, in minutes before the task time. -1 means no reminder.
/// Any other non-negative number of minutes is a custom reminder.
const reminderOptions = <int, String>{
  -1: 'Không nhắc',
  0: 'Đúng giờ',
  15: 'Trước 15 phút',
  60: 'Trước 1 giờ',
  1440: 'Trước 1 ngày',
};

/// "Trước 2 giờ 30 phút", "Trước 3 ngày", "Đúng giờ".
String remindLabel(int minutes) {
  final preset = reminderOptions[minutes];
  if (preset != null) return preset;
  if (minutes < 0) return 'Không nhắc';
  final d = minutes ~/ 1440, h = minutes % 1440 ~/ 60, m = minutes % 60;
  final parts = [
    if (d > 0) '$d ngày',
    if (h > 0) '$h giờ',
    if (m > 0) '$m phút',
  ];
  return 'Trước ${parts.join(' ')}';
}

/// Unit word for "cứ mỗi N …".
String repeatUnit(Repeat r) => switch (r) {
  Repeat.none => '',
  Repeat.daily => 'ngày',
  Repeat.weekly => 'tuần',
  Repeat.monthly => 'tháng',
  Repeat.yearly => 'năm',
  Repeat.lunarMonthly => 'tháng âm lịch',
  Repeat.lunarYearly => 'năm âm lịch',
};

class Task {
  final String id;
  String title;
  String note;
  String categoryId;

  /// First (or only) day the task happens, solar calendar, date only.
  DateTime date;

  /// Minutes after midnight, or null for an all-day task.
  int? time;
  Repeat repeat;

  /// Repeat every [interval] units of [repeat] (1 = every day/week/…).
  int interval;

  /// For weekly repeats: the weekdays (1 = Monday … 7 = Sunday).
  /// Empty means the weekday of [date].
  Set<int> weekdays;
  int remindBefore;
  bool important;

  /// True when the date was chosen on the lunar calendar; used for display.
  bool lunarPicked;

  /// Completed occurrences, by [dayKey].
  Set<String> done;
  DateTime createdAt;

  Task({
    required this.id,
    required this.title,
    required DateTime date,
    this.note = '',
    this.categoryId = 'khac',
    this.time,
    this.repeat = Repeat.none,
    int interval = 1,
    Set<int>? weekdays,
    this.remindBefore = 0,
    this.important = false,
    this.lunarPicked = false,
    Set<String>? done,
    DateTime? createdAt,
  }) : date = dateOnly(date),
       interval = interval < 1 ? 1 : interval,
       weekdays = {...?weekdays?.where((w) => w >= 1 && w <= 7)},
       done = done ?? <String>{},
       createdAt = createdAt ?? DateTime.now();

  Task copy() => Task.fromJson(toJson());

  bool get isRepeating => repeat != Repeat.none;

  /// True for the plain presets (every day, every week on the start day, …).
  bool get isSimpleRepeat =>
      interval == 1 &&
      (repeat != Repeat.weekly ||
          weekdays.isEmpty ||
          (weekdays.length == 1 && weekdays.first == date.weekday));

  /// Weekdays a weekly task falls on.
  Set<int> get activeWeekdays => weekdays.isEmpty ? {date.weekday} : weekdays;

  /// Human text: "Mỗi ngày", "Cứ 2 ngày một lần", "Thứ 2, 4, 6 hằng tuần".
  String get repeatText {
    if (repeat == Repeat.none) return repeat.label;
    final w = activeWeekdays;
    if (repeat == Repeat.weekly &&
        !(w.length == 1 && w.first == date.weekday)) {
      final days = (activeWeekdays.toList()..sort())
          .map((w) => w == 7 ? 'Chủ nhật' : 'thứ ${w + 1}')
          .join(', ');
      final every = interval == 1 ? 'hằng tuần' : 'cứ $interval tuần một lần';
      final text = '$days $every';
      return '${text[0].toUpperCase()}${text.substring(1)}';
    }
    if (interval == 1) return repeat.label;
    return 'Cứ $interval ${repeatUnit(repeat)} một lần';
  }

  /// Whether the task falls on solar day [day].
  bool occursOn(DateTime day) {
    final d = dateOnly(day);
    if (d.isBefore(date)) return false;
    switch (repeat) {
      case Repeat.none:
        return d == date;
      case Repeat.daily:
        return _daysBetween(date, d) % interval == 0;
      case Repeat.weekly:
        if (!activeWeekdays.contains(d.weekday)) return false;
        final weeks =
            _daysBetween(_monday(date), _monday(d)) ~/ 7; // whole weeks apart
        return weeks % interval == 0;
      case Repeat.monthly:
        final months = (d.year - date.year) * 12 + d.month - date.month;
        if (months % interval != 0) return false;
        final last = DateTime(d.year, d.month + 1, 0).day;
        return d.day == (date.day > last ? last : date.day);
      case Repeat.yearly:
        if (d.month != date.month) return false;
        if ((d.year - date.year) % interval != 0) return false;
        final last = DateTime(d.year, d.month + 1, 0).day;
        return d.day == (date.day > last ? last : date.day);
      case Repeat.lunarMonthly:
      case Repeat.lunarYearly:
        final start = LunarDate.fromSolar(date);
        final l = LunarDate.fromSolar(d);
        if (repeat == Repeat.lunarYearly) {
          // Anniversaries (giỗ) are observed in the regular month, not the leap one.
          if (l.leap || l.month != start.month) return false;
          if ((l.year - start.year) % interval != 0) return false;
        } else if (interval > 1) {
          // Count lunar months (leap months included) by elapsed new moons.
          final a = date.subtract(Duration(days: start.day - 1));
          final b = d.subtract(Duration(days: l.day - 1));
          final months = (_daysBetween(a, b) / 29.530589).round();
          if (months % interval != 0) return false;
        }
        if (l.day == start.day) return true;
        // Day 30 in a 29-day month moves to the last day of that month.
        if (start.day == 30 && l.day == 29) {
          return LunarDate.fromSolar(d.add(const Duration(days: 1))).day == 1;
        }
        return false;
    }
  }

  static int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

  static DateTime _monday(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));

  bool isDoneOn(DateTime day) => done.contains(dayKey(day));

  /// The moment the occurrence on [day] happens (09:00 for all-day tasks
  /// when a reminder time is needed).
  DateTime momentOn(DateTime day, {int allDayMinutes = 8 * 60}) {
    final m = time ?? allDayMinutes;
    return DateTime(day.year, day.month, day.day, m ~/ 60, m % 60);
  }

  /// Next day on/after [from] when the task happens, searching up to [days].
  DateTime? nextOccurrence(DateTime from, {int days = 800}) {
    var d = dateOnly(from);
    if (d.isBefore(date)) d = date;
    if (repeat == Repeat.none) return d == date ? d : null;
    for (var i = 0; i < days; i++) {
      if (occursOn(d)) return d;
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'note': note,
    'categoryId': categoryId,
    'date': dayKey(date),
    'time': time,
    'repeat': repeat.name,
    'interval': interval,
    'weekdays': weekdays.toList()..sort(),
    'remindBefore': remindBefore,
    'important': important,
    'lunarPicked': lunarPicked,
    'done': done.toList()..sort(),
    'createdAt': createdAt.toIso8601String(),
  };

  factory Task.fromJson(Map<String, dynamic> j) => Task(
    id: j['id'] as String,
    title: j['title'] as String? ?? '',
    note: j['note'] as String? ?? '',
    categoryId: j['categoryId'] as String? ?? 'khac',
    date: parseDayKey(j['date'] as String? ?? '') ?? DateTime.now(),
    time: j['time'] as int?,
    repeat: Repeat.parse(j['repeat'] as String?),
    interval: (j['interval'] as int?) ?? 1,
    weekdays: {...((j['weekdays'] as List?) ?? const []).cast<int>()},
    remindBefore: j['remindBefore'] as int? ?? 0,
    important: j['important'] as bool? ?? false,
    lunarPicked: j['lunarPicked'] as bool? ?? false,
    done: {...((j['done'] as List?) ?? const []).cast<String>()},
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
  );
}

/// One task on one particular day.
class Occurrence {
  final Task task;
  final DateTime day;
  const Occurrence(this.task, this.day);
  bool get done => task.isDoneOn(day);
}

int _idCounter = 0;
String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_idCounter++).toRadixString(36)}';
