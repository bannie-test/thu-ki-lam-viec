import 'package:flutter/material.dart';
import '../app.dart';
import '../core/format.dart';
import '../core/lunar.dart';
import '../models/task.dart';
import '../theme/app_theme.dart';
import 'ai_sheet.dart';
import 'nature/decor.dart';
import 'paper_calendar.dart';
import 'widgets.dart';

class TodayPage extends StatelessWidget {
  final VoidCallback onOpenCalendar;
  const TodayPage({super.key, required this.onOpenCalendar});

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    final look = Look.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final now = DateTime.now();
        final today = store.on(now);
        final overdue = store.overdue(now);
        final upcoming = store.upcoming(now, days: 7, once: true);
        final byDay = <DateTime, List<Occurrence>>{};
        for (final o in upcoming) {
          byDay.putIfAbsent(o.day, () => []).add(o);
        }
        return ListView(
          padding: EdgeInsets.fromLTRB(look.gap, 4, look.gap, 120),
          children: [
            _DayHeader(
              now: now,
              done: today.where((o) => o.done).length,
              total: today.length,
              onTap: onOpenCalendar,
            ),
            SizedBox(height: look.gap),
            const _AssistantCard(),
            if (overdue.isNotEmpty) ...[
              SectionTitle(
                'Chưa làm từ hôm trước',
                icon: Icons.history_rounded,
                color: Theme.of(context).colorScheme.error,
              ),
              for (final o in overdue) TaskTile(o, overdue: true),
            ],
            SectionTitle('Hôm nay', icon: Icons.wb_sunny_rounded),
            if (today.isEmpty)
              const EmptyNote(
                icon: Icons.spa_rounded,
                art: EmptyArt.hammock,
                text:
                    'Hôm nay chưa có việc nào. Nghỉ ngơi thôi, hoặc nhờ trợ lý ghi thêm việc nhé!',
              )
            else
              for (final o in today) TaskTile(o),
            if (byDay.isNotEmpty) ...[
              const SectionTitle('Sắp tới', icon: Icons.event_note_rounded),
              for (final e in byDay.entries) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 8, left: 4),
                  child: Text(
                    '${relativeDay(e.key, now)} · ${lunarShortLabel(LunarDate.fromSolar(e.key))}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                for (final o in e.value) TaskTile(o),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _DayHeader extends StatelessWidget {
  final DateTime now;
  final int done, total;
  final VoidCallback onTap;
  const _DayHeader({
    required this.now,
    required this.done,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    final look = Look.of(context);
    final lunar = LunarDate.fromSolar(now);
    final holidays = store.settings.showHolidays
        ? holidaysOn(now, lunar: lunar)
        : const <Holiday>[];
    final special = lunar.isFirst
        ? 'Hôm nay mùng Một'
        : (lunar.isFull ? 'Hôm nay ngày Rằm' : null);
    final a = store.settings.address;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SkyBanner(
          now: now,
          greeting: a.greet(greeting(now)),
          summary: total == 0
              ? 'Hôm nay chưa có việc nào.'
              : (done == total
                    ? 'Xong hết việc hôm nay rồi! 🎉'
                    : 'Hôm nay có $total việc, đã xong $done.'),
        ),
        SizedBox(height: look.gap),
        Semantics(
          button: true,
          hint: 'Mở lịch',
          child: GestureDetector(
            onTap: onTap,
            child: PaperCalendar(day: now, holidays: holidays),
          ),
        ),
        if (special != null) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: _Pill(icon: Icons.brightness_2_rounded, text: special),
          ),
        ],
        if (total > 0) ...[
          SizedBox(height: look.gap),
          _GrowthBar(value: done / total),
        ],
      ],
    );
  }
}

/// Greeting over a little countryside whose sky follows the clock.
class _SkyBanner extends StatelessWidget {
  final DateTime now;
  final String greeting, summary;
  const _SkyBanner({
    required this.now,
    required this.greeting,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = phaseOf(now);
    final ink = SkyScene.inkOn(phase);
    final glow = phase == DayPhase.night
        ? Colors.black.withValues(alpha: .35)
        : Colors.white.withValues(alpha: .7);
    return SceneCard(
      painter: SkyScene(phase),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 56),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 78),
        child: FractionallySizedBox(
          widthFactor: .7,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: ink,
                  shadows: [Shadow(color: glow, blurRadius: 8)],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                summary,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w600,
                  shadows: [Shadow(color: glow, blurRadius: 8)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Progress drawn as a vine that grows a leaf for every step.
class _GrowthBar extends StatelessWidget {
  final double value;
  const _GrowthBar({required this.value});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Đã xong ${(value * 100).round()} phần trăm',
      child: Row(
        children: [
          const Sprig(color: Nature.moss, size: 26),
          const SizedBox(width: 6),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: value,
                minHeight: 12,
                color: Nature.leaf,
                backgroundColor: scheme.primary.withValues(alpha: .1),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            value >= 1 ? Icons.local_florist_rounded : Icons.eco_rounded,
            color: value >= 1 ? Nature.petal : Nature.moss,
            size: 26,
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Pill({required this.icon, required this.text});
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(40),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: scheme.onTertiaryContainer),
          const SizedBox(width: 6),
          Text(
            text,
            style: TextStyle(
              color: scheme.onTertiaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Big, inviting entry point for the AI assistant.
class _AssistantCard extends StatelessWidget {
  const _AssistantCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final look = Look.of(context);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openAiSheet(context),
        child: CustomPaint(
          painter: LeafWatermark(scheme.secondary, alpha: .08),
          child: Padding(
            padding: EdgeInsets.all(look.gap),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer,
                    borderRadius: leafRadius(56),
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: scheme.onSecondaryContainer,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nhờ trợ lý ghi việc',
                        style: theme.textTheme.titleMedium,
                      ),
                      Text(
                        'Nói hoặc gõ, ví dụ: "Mai 7 giờ sáng uống thuốc"',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Nói để thêm việc',
                  iconSize: 30,
                  style: IconButton.styleFrom(
                    minimumSize: Size(look.touch, look.touch),
                  ),
                  onPressed: () => openAiSheet(context, listen: true),
                  icon: const Icon(Icons.mic_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
