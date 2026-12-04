import 'package:flutter/material.dart';
import '../app.dart';
import '../core/format.dart';
import '../models/task.dart';
import '../theme/app_theme.dart';
import 'nature/decor.dart';
import 'widgets.dart';

/// Full-screen alarm shown when a reminder rings (or is tapped): what to do,
/// with three big buttons.
class AlarmPage extends StatelessWidget {
  final Task task;
  final DateTime day;
  final int? notificationId;
  const AlarmPage({
    super.key,
    required this.task,
    required this.day,
    this.notificationId,
  });

  @override
  Widget build(BuildContext context) {
    final s = Services.of(context);
    final store = s.store;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final look = Look.of(context);
    final a = store.settings.address;
    final cat = store.category(task.categoryId);
    final now = DateTime.now();
    final minutes = store.settings.snoozeMinutes;
    final late = task.time != null && task.momentOn(day).isBefore(now);

    Future<void> finish(Future<void> Function() action, String message) async {
      final nav = Navigator.of(context);
      final messenger = ScaffoldMessenger.of(context);
      await s.reminders.dismiss(notificationId);
      await action();
      nav.pop();
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }

    return Scaffold(
      backgroundColor: Color.alphaBlend(
        scheme.primary.withValues(alpha: .08),
        scheme.surface,
      ),
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.all(look.gap * 1.5),
          children: [
            SceneCard(
              painter: SkyScene(
                phaseOf(now) == DayPhase.night ? DayPhase.night : DayPhase.dawn,
              ),
              height: 190,
              child: Align(
                alignment: const Alignment(-.6, -.1),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: cat.colorValue,
                    borderRadius: leafRadius(120),
                    border: Border.all(color: Colors.white, width: 4),
                    boxShadow: [
                      BoxShadow(
                        color: cat.colorValue.withValues(alpha: .45),
                        blurRadius: 30,
                        spreadRadius: 6,
                      ),
                    ],
                  ),
                  child: Icon(cat.iconData, color: Colors.white, size: 64),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              () {
                final lead = late ? 'đã đến giờ rồi' : 'đến giờ rồi';
                return a.call.isEmpty
                    ? '${lead[0].toUpperCase()}${lead.substring(1)}${a.a}'
                    : '${a.call}$lead${a.a}';
              }(),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                color: scheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${task.important ? '⭐ ' : ''}${task.title}',
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              [
                relativeDay(day, now),
                if (task.time != null) clock(task.time!),
                cat.name,
              ].join(' · '),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.onSurface,
              ),
            ),
            if (task.note.isNotEmpty) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: EdgeInsets.all(look.gap),
                  child: Text(task.note, style: theme.textTheme.bodyLarge),
                ),
              ),
            ],
            const SizedBox(height: 32),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: Size.fromHeight(look.touch + 12),
              ),
              onPressed: () => finish(
                () => store.setDone(task, day, true),
                'Đã đánh dấu xong "${task.title}"',
              ),
              icon: const Icon(Icons.check_circle_rounded, size: 30),
              label: const Text('Đã làm xong'),
            ),
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                minimumSize: Size.fromHeight(look.touch + 4),
                backgroundColor: scheme.surface,
                foregroundColor: scheme.primary,
              ),
              onPressed: () {
                final at = DateTime.now().add(Duration(minutes: minutes));
                finish(
                  () => store.snooze(task, day, at),
                  'Sẽ nhắc lại lúc ${clock(at.hour * 60 + at.minute)}',
                );
              },
              icon: const Icon(Icons.snooze_rounded, size: 28),
              label: Text('Nhắc lại sau $minutes phút'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: Size.fromHeight(look.touch),
              ),
              onPressed: () async {
                final nav = Navigator.of(context);
                await s.reminders.dismiss(notificationId);
                nav.pop();
              },
              icon: const Icon(Icons.notifications_off_rounded),
              label: const Text('Tắt chuông'),
            ),
            const SizedBox(height: 16),
            EmptyNote(
              icon: Icons.info_outline_rounded,
              text: task.isRepeating
                  ? 'Việc này lặp lại: ${task.repeatText.toLowerCase()}.'
                  : 'Có thể xem lại việc này ở trang Hôm nay.',
            ),
          ],
        ),
      ),
    );
  }
}
