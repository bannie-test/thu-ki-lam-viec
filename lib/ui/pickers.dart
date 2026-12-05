import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/format.dart';
import '../models/task.dart';
import '../theme/app_theme.dart';

/// Part of the day for a time: "sáng", "trưa", "chiều", "tối", "đêm".
String dayPart(int minutes) {
  final h = minutes ~/ 60;
  if (h < 4) return 'đêm';
  if (h < 11) return 'sáng';
  if (h < 13) return 'trưa';
  if (h < 18) return 'chiều';
  if (h < 22) return 'tối';
  return 'đêm';
}

/// Keeps text inside the compact pickers readable without overflowing,
/// however large the phone's and the app's text size are.
Widget _capText(BuildContext context, Widget child, {double max = 1.3}) {
  final mq = MediaQuery.of(context);
  return MediaQuery(
    data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: max)),
    child: child,
  );
}

Future<T?> _sheet<T>(BuildContext context, WidgetBuilder builder) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (c) => _capText(
        c,
        Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
          child: SingleChildScrollView(child: builder(c)),
        ),
      ),
    );

Widget _actions(BuildContext context, VoidCallback onOk, {String ok = 'Chọn'}) {
  final look = Look.of(context);
  return Padding(
    padding: EdgeInsets.fromLTRB(look.gap, 8, look.gap, look.gap),
    child: Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Thôi'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton(onPressed: onOk, child: Text(ok)),
        ),
      ],
    ),
  );
}

Widget _title(BuildContext context, String text, {String? sub}) {
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
    child: Column(
      children: [
        Text(text, style: theme.textTheme.titleLarge),
        if (sub != null)
          Text(
            sub,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
      ],
    ),
  );
}

// ---------------------------------------------------------------- Time ----

/// Two scroll wheels (hour, minute) in a bottom sheet. Returns minutes after
/// midnight, or null when cancelled.
Future<int?> pickTime(BuildContext context, int? initial) =>
    _sheet<int>(context, (c) => _TimeSheet(initial ?? 8 * 60));

class _TimeSheet extends StatefulWidget {
  final int initial;
  const _TimeSheet(this.initial);
  @override
  State<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends State<_TimeSheet> {
  late int hour = widget.initial ~/ 60;

  /// Every minute, so any time can be picked (07:03, 21:47…).
  static final List<int> minutes = [for (var m = 0; m < 60; m++) m];
  late int minute = widget.initial % 60;
  late final hours = FixedExtentScrollController(initialItem: hour);
  late final mins = FixedExtentScrollController(
    initialItem: minutes.indexOf(minute),
  );

  @override
  void dispose() {
    hours.dispose();
    mins.dispose();
    super.dispose();
  }

  int get value => hour * 60 + minute;

  void _jump(int m) {
    setState(() {
      hour = m ~/ 60;
      minute = m % 60;
    });
    hours.animateToItem(
      hour,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
    final i = minutes.indexOf(minute);
    if (i >= 0) {
      mins.animateToItem(
        i,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  Widget _wheel(
    FixedExtentScrollController c,
    int count,
    String Function(int) text,
    ValueChanged<int> onChanged,
    String label,
  ) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(label, style: theme.textTheme.labelLarge),
          SizedBox(
            height: 180,
            child: CupertinoPicker(
              scrollController: c,
              itemExtent: 48,
              looping: true,
              selectionOverlay: Container(
                margin: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onSelectedItemChanged: onChanged,
              children: [
                for (var i = 0; i < count; i++)
                  Center(
                    child: Text(
                      text(i),
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _title(context, 'Chọn giờ'),
        Text(
          '${clock(value)} ${dayPart(value)}',
          key: const ValueKey('time-preview'),
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Row(
            children: [
              _wheel(hours, 24, two, (i) => setState(() => hour = i), 'Giờ'),
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text(':', style: theme.textTheme.headlineMedium),
              ),
              _wheel(
                mins,
                minutes.length,
                (i) => two(minutes[i]),
                (i) => setState(() => minute = minutes[i]),
                'Phút',
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final m in const [6 * 60, 9 * 60, 12 * 60, 15 * 60, 19 * 60])
              ActionChip(label: Text(clock(m)), onPressed: () => _jump(m)),
          ],
        ),
        _actions(context, () => Navigator.pop(context, value)),
      ],
    );
  }
}

// ------------------------------------------------------------- Numbers ----

class _Stepper extends StatelessWidget {
  static const min = 1, max = 99;
  final int value;
  final ValueChanged<int> onChanged;
  final String? suffix;
  const _Stepper({required this.value, required this.onChanged, this.suffix});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton.filledTonal(
          tooltip: 'Bớt',
          iconSize: 30,
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        Container(
          constraints: const BoxConstraints(minWidth: 72),
          alignment: Alignment.center,
          child: Text(
            '$value',
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Thêm',
          iconSize: 30,
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_rounded),
        ),
        if (suffix != null) ...[
          const SizedBox(width: 12),
          Flexible(child: Text(suffix!, style: theme.textTheme.titleMedium)),
        ],
      ],
    );
  }
}

// -------------------------------------------------------------- Repeat ----

typedef RepeatChoice = ({Repeat repeat, int interval, Set<int> weekdays});

/// "Cứ mỗi N ngày / tuần (chọn thứ) / tháng / năm / tháng âm / năm âm".
Future<RepeatChoice?> pickCustomRepeat(BuildContext context, Task task) =>
    _sheet<RepeatChoice>(context, (c) => _RepeatSheet(task));

class _RepeatSheet extends StatefulWidget {
  final Task task;
  const _RepeatSheet(this.task);
  @override
  State<_RepeatSheet> createState() => _RepeatSheetState();
}

class _RepeatSheetState extends State<_RepeatSheet> {
  late Repeat repeat = widget.task.repeat == Repeat.none
      ? Repeat.daily
      : widget.task.repeat;
  late int interval = widget.task.interval;
  late Set<int> weekdays = {...widget.task.activeWeekdays};

  Task get preview => widget.task.copy()
    ..repeat = repeat
    ..interval = interval
    ..weekdays = repeat == Repeat.weekly ? {...weekdays} : <int>{};

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final look = Look.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context, 'Lặp lại theo ý mình', sub: preview.repeatText),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: look.gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Theo', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final r in Repeat.values.skip(1))
                    ChoiceChip(
                      label: Text(repeatUnit(r)),
                      avatar: r.isLunar
                          ? const Icon(Icons.nightlight_round, size: 18)
                          : null,
                      showCheckmark: !r.isLunar,
                      selected: repeat == r,
                      onSelected: (_) => setState(() => repeat = r),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Cứ mỗi', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              _Stepper(
                value: interval,
                onChanged: (v) => setState(() => interval = v),
                suffix: repeatUnit(repeat),
              ),
              if (repeat == Repeat.weekly) ...[
                const SizedBox(height: 16),
                Text('Vào các ngày', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var w = 1; w <= 7; w++)
                      FilterChip(
                        label: Text(w == 7 ? 'CN' : 'T${w + 1}'),
                        selected: weekdays.contains(w),
                        onSelected: (on) => setState(() {
                          if (on) {
                            weekdays.add(w);
                          } else if (weekdays.length > 1) {
                            weekdays.remove(w);
                          }
                        }),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        _actions(
          context,
          () => Navigator.pop<RepeatChoice>(context, (
            repeat: repeat,
            interval: interval,
            weekdays: repeat == Repeat.weekly ? {...weekdays} : <int>{},
          )),
        ),
      ],
    );
  }
}

// -------------------------------------------------------------- Remind ----

/// "Trước N phút / giờ / ngày". Returns minutes.
Future<int?> pickCustomRemind(BuildContext context, int current) =>
    _sheet<int>(context, (c) => _RemindSheet(current));

class _RemindSheet extends StatefulWidget {
  final int current;
  const _RemindSheet(this.current);
  @override
  State<_RemindSheet> createState() => _RemindSheetState();
}

class _RemindSheetState extends State<_RemindSheet> {
  static const units = {'phút': 1, 'giờ': 60, 'ngày': 1440};
  late String unit;
  late int amount;

  @override
  void initState() {
    super.initState();
    final c = widget.current <= 0 ? 30 : widget.current;
    if (c % 1440 == 0) {
      unit = 'ngày';
    } else if (c % 60 == 0) {
      unit = 'giờ';
    } else {
      unit = 'phút';
    }
    amount = (c ~/ units[unit]!).clamp(1, 99);
  }

  int get minutes => amount * units[unit]!;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final look = Look.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context, 'Nhắc trước bao lâu?', sub: remindLabel(minutes)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: look.gap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Stepper(
                value: amount,
                onChanged: (v) => setState(() => amount = v),
              ),
              const SizedBox(height: 16),
              Text('Đơn vị', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: [
                  for (final u in units.keys)
                    ButtonSegment(value: u, label: Text(u)),
                ],
                selected: {unit},
                onSelectionChanged: (v) => setState(() {
                  // Start each unit from a usual value: 30 phút, 1 giờ, 1 ngày.
                  unit = v.first;
                  amount = unit == 'phút' ? 30 : 1;
                }),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _actions(context, () => Navigator.pop(context, minutes)),
      ],
    );
  }
}
