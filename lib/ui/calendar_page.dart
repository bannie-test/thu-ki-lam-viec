import 'package:flutter/material.dart';
import '../app.dart';
import '../core/format.dart';
import '../core/lunar.dart';
import '../theme/app_theme.dart';
import 'almanac_card.dart';
import 'nature/decor.dart';
import 'task_editor.dart';
import 'widgets.dart';

/// Month calendar. Solar mode shows solar days with the lunar day small
/// underneath; lunar mode shows only the lunar calendar.
class CalendarPage extends StatefulWidget {
  final ValueNotifier<DateTime> selected;
  const CalendarPage({super.key, required this.selected});
  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  bool lunarMode = false;
  late DateTime anchor = widget.selected.value;

  DateTime get selected => widget.selected.value;
  set selected(DateTime d) => widget.selected.value = dateOnly(d);

  /// Days shown in the grid for the current mode.
  List<DateTime> _days() {
    if (!lunarMode) {
      final count = DateTime(anchor.year, anchor.month + 1, 0).day;
      return [
        for (var i = 1; i <= count; i++) DateTime(anchor.year, anchor.month, i),
      ];
    }
    final l = LunarDate.fromSolar(anchor);
    final first = anchor.subtract(Duration(days: l.day - 1));
    final len = LunarDate.fromSolar(first).monthLength;
    return [
      for (var i = 0; i < len; i++)
        DateTime(first.year, first.month, first.day + i),
    ];
  }

  void _move(int delta) {
    setState(() {
      if (!lunarMode) {
        anchor = DateTime(anchor.year, anchor.month + delta, 1);
      } else {
        final days = _days();
        anchor = delta < 0
            ? days.first.subtract(const Duration(days: 1))
            : days.last.add(const Duration(days: 1));
        anchor = anchor.subtract(
          Duration(days: LunarDate.fromSolar(anchor).day - 1),
        );
      }
    });
  }

  void _today() => setState(() {
    selected = DateTime.now();
    anchor = selected;
  });

  String _header(List<DateTime> days) {
    if (!lunarMode) return 'Tháng ${anchor.month}, ${anchor.year}';
    final l = LunarDate.fromSolar(days.first);
    return 'Tháng ${lunarMonthName(l.month)}${l.leap ? ' nhuận' : ''}';
  }

  String _subHeader(List<DateTime> days) {
    if (!lunarMode) {
      final a = LunarDate.fromSolar(days.first),
          b = LunarDate.fromSolar(days.last);
      final m = a.month == b.month
          ? 'tháng ${a.month}'
          : 'tháng ${a.month} – ${b.month}';
      return 'Âm lịch $m · ${canChiYear(b.year)}';
    }
    final l = LunarDate.fromSolar(days.first);
    return 'Năm ${canChiYear(l.year)} · ${days.length == 30 ? 'tháng đủ' : 'tháng thiếu'}';
  }

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final look = Look.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([store, widget.selected]),
      builder: (context, _) {
        final days = _days();
        final mondayFirst = store.settings.weekStartsMonday;
        final firstCol = mondayFirst
            ? days.first.weekday - 1
            : days.first.weekday % 7;
        final labels = mondayFirst
            ? weekdayShort
            : ['CN', ...weekdayShort.take(6)];
        final dayTasks = store.on(selected);
        final lunarSel = LunarDate.fromSolar(selected);
        final holidays = store.settings.showHolidays
            ? holidaysOn(
                selected,
                lunar: lunarSel,
              ).where((h) => !lunarMode || h.lunar).toList()
            : const <Holiday>[];

        return ListView(
          key: const PageStorageKey('calendar-list'),
          padding: EdgeInsets.fromLTRB(look.gap, 4, look.gap, 120),
          children: [
            SegmentedButton<bool>(
              style: SegmentedButton.styleFrom(
                minimumSize: Size(0, look.touch - 4),
                textStyle: theme.textTheme.titleMedium,
              ),
              segments: const [
                ButtonSegment(
                  value: false,
                  icon: Icon(Icons.wb_sunny_rounded),
                  label: Text('Dương lịch'),
                ),
                ButtonSegment(
                  value: true,
                  icon: Icon(Icons.nightlight_round),
                  label: Text('Âm lịch'),
                ),
              ],
              selected: {lunarMode},
              onSelectionChanged: (v) => setState(() {
                lunarMode = v.first;
                anchor = selected;
              }),
            ),
            SizedBox(height: look.gap * .75),
            SceneCard(
              painter: SeasonScene(
                seasonOfMonth(
                  lunarMode
                      ? LunarDate.fromSolar(days.first).month
                      : anchor.month,
                ),
                dark: theme.brightness == Brightness.dark,
              ),
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Tháng trước',
                        iconSize: 30,
                        onPressed: () => _move(-1),
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              _header(days),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _subHeader(days),
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Tháng sau',
                        iconSize: 30,
                        onPressed: () => _move(1),
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _SeasonTag(
                    seasonOfMonth(
                      lunarMode
                          ? LunarDate.fromSolar(days.first).month
                          : anchor.month,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                child: Column(
                  children: [
                    Row(
                      children: [
                        for (final l in labels)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Text(
                                l,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: l == 'CN'
                                      ? scheme.error
                                      : (l == 'T7'
                                            ? scheme.primary
                                            : scheme.onSurfaceVariant),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    Divider(height: 1, color: scheme.outlineVariant),
                    const SizedBox(height: 4),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: firstCol + days.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        childAspectRatio:
                            lunarMode || !store.settings.showLunarInGrid
                            ? .95
                            : .8,
                      ),
                      itemBuilder: (context, i) {
                        if (i < firstCol) return const SizedBox.shrink();
                        final d = days[i - firstCol];
                        return _DayCell(
                          day: d,
                          lunarMode: lunarMode,
                          selected: sameDay(d, selected),
                          onTap: () => setState(() => selected = d),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    _Legend(lunarMode: lunarMode),
                  ],
                ),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _today,
                icon: const Icon(Icons.today_rounded),
                label: const Text('Về hôm nay'),
              ),
            ),
            if (lunarMode) ...[
              Text(lunarLongLabel(lunarSel), style: theme.textTheme.titleLarge),
              Text(
                weekdayName(selected),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              Text(longDate(selected), style: theme.textTheme.titleLarge),
              Text(
                'Âm lịch: ${lunarLongLabel(lunarSel)}',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (holidays.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '🎉 ${holidays.map((h) => h.name).join(' · ')}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: scheme.tertiary,
                  ),
                ),
              ),
            SizedBox(height: look.gap * .75),
            AlmanacCard(day: selected, initiallyExpanded: lunarMode),
            SizedBox(height: look.gap * .75),
            if (dayTasks.isEmpty)
              const EmptyNote(
                icon: Icons.event_available_rounded,
                art: EmptyArt.lotus,
                text: 'Ngày này chưa có việc nào.',
              )
            else
              for (final o in dayTasks) TaskTile(o),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => openTaskEditor(context, initialDate: selected),
              icon: const Icon(Icons.add_rounded),
              label: Text(
                lunarMode
                    ? 'Thêm việc ngày ${lunarSel.day}/${lunarSel.month} âm'
                    : 'Thêm việc ngày ${selected.day}/${selected.month}',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Legend extends StatelessWidget {
  final bool lunarMode;
  const _Legend({required this.lunarMode});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget item(Widget mark, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(width: 6),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    return Wrap(
      spacing: 16,
      runSpacing: 4,
      alignment: WrapAlignment.center,
      children: [
        item(
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: scheme.primary, width: 2),
            ),
          ),
          'Hôm nay',
        ),
        item(
          Icon(Icons.brightness_2_rounded, size: 14, color: scheme.error),
          'Rằm, mùng Một',
        ),
        item(
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: scheme.secondary,
              shape: BoxShape.circle,
            ),
          ),
          'Có việc',
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool lunarMode, selected;
  final VoidCallback onTap;
  const _DayCell({
    required this.day,
    required this.lunarMode,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final look = Look.of(context);
    final l = LunarDate.fromSolar(day);
    final isToday = sameDay(day, DateTime.now());
    final special = l.isFirst || l.isFull;
    final holiday =
        store.settings.showHolidays &&
        holidaysOn(day, lunar: l).any((h) => !lunarMode || h.lunar);
    final tasks = store.on(day);
    final colors = {
      for (final o in tasks) store.category(o.task.categoryId).colorValue,
    }.take(3).toList();

    final big = lunarMode ? lunarCellLabel(l) : '${day.day}';
    final small = !lunarMode && store.settings.showLunarInGrid
        ? lunarCellLabel(l)
        : null;
    final red = day.weekday == 7 || holiday || (lunarMode && special);
    final fg = selected
        ? scheme.onPrimary
        : (red ? scheme.error : scheme.onSurface);
    final smallColor = selected
        ? scheme.onPrimary
        : (special ? scheme.error : scheme.onSurfaceVariant);

    return Semantics(
      button: true,
      selected: selected,
      label: lunarMode
          ? '${lunarLongLabel(l)}${tasks.isEmpty ? '' : ', ${tasks.length} việc'}'
          : '${longDate(day)}, âm lịch ${l.day} tháng ${l.month}${tasks.isEmpty ? '' : ', ${tasks.length} việc'}',
      child: InkWell(
        borderRadius: BorderRadius.circular(look.radius * .6),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary
                : (isToday ? scheme.primaryContainer : null),
            borderRadius: leafRadius(look.radius * 1.6),
            border: isToday && !selected
                ? Border.all(color: scheme.primary, width: 2)
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    big,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: fg,
                      fontSize: 22,
                      fontWeight: isToday || selected
                          ? FontWeight.w800
                          : FontWeight.w600,
                      height: 1.1,
                    ),
                  ),
                  if (small != null)
                    Text(
                      small,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: smallColor,
                        fontSize: 13,
                        fontWeight: special ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  const SizedBox(height: 3),
                  SizedBox(
                    height: 7,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final c in colors)
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.symmetric(horizontal: 1.5),
                            decoration: BoxDecoration(
                              color: selected ? scheme.onPrimary : c,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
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

class _SeasonTag extends StatelessWidget {
  final Season season;
  const _SeasonTag(this.season);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = switch (season) {
      Season.spring => Icons.local_florist_rounded,
      Season.summer => Icons.water_drop_rounded,
      Season.autumn => Icons.eco_rounded,
      Season.winter => Icons.park_rounded,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: .8),
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(
            season.label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
