import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app.dart';
import '../core/almanac.dart';
import '../theme/app_theme.dart';

Color ratingColor(Rating r, ColorScheme scheme) => switch (r) {
  Rating.good => const Color(0xFF2E7D32),
  Rating.fair => scheme.onSurfaceVariant,
  Rating.bad => scheme.error,
};

/// Asks for the user's birth year (for "xem ngày hợp tuổi"). 0 clears it.
Future<int?> askBirthYear(BuildContext context, int current) {
  final c = TextEditingController(text: current > 0 ? '$current' : '');
  final now = DateTime.now().year;
  return showDialog<int>(
    context: context,
    builder: (d) => StatefulBuilder(
      builder: (d, setState) {
        final y = int.tryParse(c.text);
        final valid = y != null && y >= 1900 && y <= now;
        return AlertDialog(
          icon: const Icon(Icons.cake_rounded, size: 36),
          title: const Text('Năm sinh'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Năm sinh dương lịch, ví dụ 1961. Sinh trước Tết thì nhập năm trước đó. Chỉ lưu trên máy.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: c,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                style: Theme.of(d).textTheme.titleLarge,
                decoration: InputDecoration(
                  labelText: 'Năm sinh',
                  helperText: valid
                      ? 'Tuổi ${canChiOfYear(y)}'
                      : 'Từ 1900 đến $now',
                ),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
          actions: [
            if (current > 0)
              TextButton(
                onPressed: () => Navigator.pop(d, 0),
                child: const Text('Xóa'),
              ),
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('Thôi'),
            ),
            FilledButton(
              onPressed: valid ? () => Navigator.pop(d, y) : null,
              child: const Text('Lưu'),
            ),
          ],
        );
      },
    ),
  );
}

String canChiOfYear(int year) =>
    '${can[(year + 6) % 10]} ${chi[(year + 8) % 12]}';

/// "Xem ngày": can chi, hoàng đạo, trực, giờ tốt and the day for the user's
/// age. Collapsed it shows a one-line verdict; tapping opens the details.
class AlmanacCard extends StatelessWidget {
  final DateTime day;
  final bool initiallyExpanded;
  const AlmanacCard({
    super.key,
    required this.day,
    this.initiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final store = Services.of(context).store;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final look = Look.of(context);
    final a = DayAlmanac.of(day);
    final verdict = ratingColor(a.rating, scheme);
    final birth = store.settings.birthYear;

    Widget row(String label, String value, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );

    Widget heading(String text, IconData icon) => Padding(
      padding: const EdgeInsets.only(top: 14, bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 22, color: scheme.primary),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.titleMedium?.copyWith(
                color: scheme.primary,
              ),
            ),
          ),
        ],
      ),
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        key: PageStorageKey(
          'almanac-${day.toIso8601String()}-$initiallyExpanded',
        ),
        initiallyExpanded: initiallyExpanded,
        tilePadding: EdgeInsets.symmetric(horizontal: look.gap, vertical: 4),
        childrenPadding: EdgeInsets.fromLTRB(look.gap, 0, look.gap, look.gap),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        leading: CircleAvatar(
          radius: 22,
          backgroundColor: verdict.withValues(alpha: .15),
          child: Icon(
            a.hoangDao ? Icons.wb_sunny_rounded : Icons.cloud_rounded,
            color: verdict,
          ),
        ),
        title: Text('Xem ngày tốt xấu', style: theme.textTheme.titleMedium),
        subtitle: Text(
          '${a.hoangDao ? 'Hoàng đạo' : 'Hắc đạo'} · ${a.rating.label} · Ngày ${a.dayCC}',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: verdict,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: verdict.withValues(alpha: .1),
              borderRadius: BorderRadius.circular(look.radius * .6),
            ),
            child: Text(
              a.hoangDao
                  ? 'Ngày ${a.god.name} hoàng đạo, trực ${a.truc.name}. ${a.rating == Rating.good ? 'Ngày tốt, thuận cho việc quan trọng.' : 'Ngày khá, việc thường làm được.'}'
                  : 'Ngày ${a.god.name} hắc đạo, trực ${a.truc.name}. ${a.rating == Rating.bad ? 'Nên tránh việc lớn, làm việc quen thuộc thì được.' : 'Ngày bình thường, cân nhắc việc lớn.'}',
              style: theme.textTheme.bodyLarge,
            ),
          ),
          heading('Can chi', Icons.auto_awesome_rounded),
          row('Ngày', a.dayCC.name),
          row('Tháng', a.monthCC.name),
          row('Năm', a.yearCC.name),
          row('Tiết khí', a.tietKhi),
          heading('Giờ hoàng đạo (giờ tốt)', Icons.schedule_rounded),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final h in a.goodHours)
                Chip(
                  avatar: const Icon(Icons.star_rounded, size: 18),
                  label: Text('${chi[h.chiIndex]} ${h.range}'),
                ),
            ],
          ),
          heading('Trực ${a.truc.name}', Icons.checklist_rounded),
          row('Nên', a.truc.good, color: ratingColor(Rating.good, scheme)),
          row('Kiêng', a.truc.avoid, color: scheme.error),
          row(
            'Xung',
            'Tuổi ${chi[a.clashChi]} (${conGiap[a.clashChi].toLowerCase()}) nên cẩn thận',
          ),
          heading('Ngày này với tuổi của mình', Icons.person_rounded),
          if (birth > 0) ...[
            Builder(
              builder: (context) {
                final m = a.forBirthYear(birth);
                return Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '${m.rating.label}: ',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: ratingColor(m.rating, scheme),
                        ),
                      ),
                      TextSpan(text: m.text),
                    ],
                  ),
                  style: theme.textTheme.bodyLarge,
                );
              },
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _setBirth(context),
                icon: const Icon(Icons.edit_rounded),
                label: Text('Năm sinh $birth (${canChiOfYear(birth)})'),
              ),
            ),
          ] else
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.tonalIcon(
                onPressed: () => _setBirth(context),
                icon: const Icon(Icons.cake_rounded),
                label: const Text('Nhập năm sinh để xem'),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            'Theo lịch vạn niên truyền thống, chỉ để tham khảo.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  static Future<void> _setBirth(BuildContext context) async {
    final store = Services.of(context).store;
    final y = await askBirthYear(context, store.settings.birthYear);
    if (y != null) await store.updateSettings((s) => s.birthYear = y);
  }
}
