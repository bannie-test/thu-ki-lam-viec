import 'package:flutter/material.dart';
import '../app.dart';
import '../core/format.dart';
import '../core/lunar.dart';
import '../models/category.dart';
import '../models/task.dart';
import '../theme/app_theme.dart';
import 'nature/decor.dart';
import 'task_editor.dart';

/// Leaf-shaped badge with the category icon.
class CategoryBadge extends StatelessWidget {
  final Category category;
  final double size;
  final bool faded;
  const CategoryBadge({
    super.key,
    required this.category,
    this.size = 52,
    this.faded = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = category.colorValue;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(
              c,
              Colors.white,
              .18,
            )!.withValues(alpha: faded ? .35 : 1),
            c.withValues(alpha: faded ? .35 : 1),
          ],
        ),
        borderRadius: leafRadius(size),
      ),
      child: Icon(category.iconData, color: Colors.white, size: size * .52),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final IconData? icon;
  final Color? color;
  final Widget? trailing;
  const SectionTitle(
    this.text, {
    super.key,
    this.icon,
    this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            LeafIcon(icon!, color: c),
            const SizedBox(width: 10),
          ],
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.titleLarge?.copyWith(color: c),
            ),
          ),
          const SizedBox(width: 6),
          Sprig(color: c.withValues(alpha: .45)),
          const Spacer(),
          ?trailing,
        ],
      ),
    );
  }
}

String repeatShort(Repeat r) => switch (r) {
  Repeat.none => '',
  Repeat.daily => 'Hằng ngày',
  Repeat.weekly => 'Hằng tuần',
  Repeat.monthly => 'Hằng tháng',
  Repeat.yearly => 'Hằng năm',
  Repeat.lunarMonthly => 'Hằng tháng âm',
  Repeat.lunarYearly => 'Hằng năm âm',
};

/// Big, readable task card with a large tick button.
class TaskTile extends StatelessWidget {
  final Occurrence occurrence;
  final bool showDate;
  final bool overdue;
  const TaskTile(
    this.occurrence, {
    super.key,
    this.showDate = false,
    this.overdue = false,
  });

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    final theme = Theme.of(context);
    final look = Look.of(context);
    final t = occurrence.task;
    final cat = store.category(t.categoryId);
    final done = occurrence.done;
    final now = DateTime.now();
    final meta = <(IconData, String)>[
      if (showDate || overdue)
        (Icons.calendar_today_rounded, relativeDay(occurrence.day, now)),
      (Icons.schedule_rounded, t.time == null ? 'Cả ngày' : clock(t.time!)),
      if (t.lunarPicked || t.repeat.isLunar)
        (
          Icons.nightlight_round,
          lunarShortLabel(LunarDate.fromSolar(occurrence.day)),
        ),
      if (t.isRepeating)
        (
          Icons.repeat_rounded,
          (t.isSimpleRepeat ? repeatShort(t.repeat) : t.repeatText),
        ),
    ];
    final muted = theme.colorScheme.onSurfaceVariant;

    return Padding(
      padding: EdgeInsets.only(bottom: look.gap * .75),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openTaskEditor(context, existing: t),
          child: CustomPaint(
            painter: LeafWatermark(cat.colorValue, alpha: done ? .05 : .1),
            child: Padding(
              padding: EdgeInsets.fromLTRB(12, look.gap * .8, 8, look.gap * .8),
              child: Row(
                children: [
                  CategoryBadge(category: cat, faded: done),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          TextSpan(
                            children: [
                              if (t.important && !done)
                                WidgetSpan(
                                  alignment: PlaceholderAlignment.middle,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: Icon(
                                      Icons.star_rounded,
                                      color: Colors.amber.shade700,
                                      size: 24,
                                    ),
                                  ),
                                ),
                              TextSpan(text: t.title),
                            ],
                          ),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize:
                                (theme.textTheme.titleMedium?.fontSize ?? 16) *
                                1.12,
                            decoration: done
                                ? TextDecoration.lineThrough
                                : null,
                            color: done ? muted : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 12,
                          runSpacing: 2,
                          children: [
                            for (final (icon, label) in meta)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    icon,
                                    size: 18,
                                    color: overdue
                                        ? theme.colorScheme.error
                                        : muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      label,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: overdue
                                                ? theme.colorScheme.error
                                                : muted,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                        if (t.note.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            t.note,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  DoneButton(occurrence: occurrence),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DoneButton extends StatelessWidget {
  final Occurrence occurrence;
  const DoneButton({super.key, required this.occurrence});

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    final scheme = Theme.of(context).colorScheme;
    final done = occurrence.done;
    final size = Look.of(context).touch;
    return Semantics(
      button: true,
      checked: done,
      label: done ? 'Đã xong. Chạm để bỏ đánh dấu' : 'Chạm để đánh dấu đã xong',
      child: InkResponse(
        radius: size * .6,
        onTap: () async {
          final messenger = ScaffoldMessenger.of(context);
          await store.setDone(occurrence.task, occurrence.day, !done);
          if (!done) {
            messenger.hideCurrentSnackBar();
            messenger.showSnackBar(
              SnackBar(
                content: Text(
                  'Giỏi quá! Đã xong "${occurrence.task.title}" 🎉',
                ),
                action: SnackBarAction(
                  label: 'Hoàn tác',
                  onPressed: () =>
                      store.setDone(occurrence.task, occurrence.day, false),
                ),
              ),
            );
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutBack,
          width: size,
          height: size,
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(
            color: done ? Nature.leaf : Colors.transparent,
            borderRadius: done
                ? leafRadius(size)
                : BorderRadius.circular(size / 2),
            border: Border.all(
              color: done ? Nature.leaf : scheme.outline,
              width: 3,
            ),
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
            child: done
                ? Icon(
                    Icons.local_florist_rounded,
                    key: const ValueKey('done'),
                    size: size * .58,
                    color: Colors.white,
                  )
                : Icon(
                    Icons.check_rounded,
                    key: const ValueKey('todo'),
                    size: size * .6,
                    color: scheme.outlineVariant,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Friendly empty state with a small nature illustration (or an icon).
class EmptyNote extends StatelessWidget {
  final IconData icon;
  final String text;
  final EmptyArt? art;
  const EmptyNote({
    super.key,
    required this.icon,
    required this.text,
    this.art,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: EdgeInsets.all(art == null ? 20 : 16),
        child: Row(
          children: [
            if (art != null)
              EmptyArtwork(art!)
            else
              LeafIcon(icon, color: theme.colorScheme.primary, size: 52),
            const SizedBox(width: 16),
            Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
          ],
        ),
      ),
    );
  }
}
