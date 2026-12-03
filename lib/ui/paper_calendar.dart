import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../core/almanac.dart';
import '../core/format.dart';
import '../core/lunar.dart';

/// A tear-off daily calendar page ("lịch bloc"), the kind hung on the wall in
/// Vietnamese homes: month band on top, a huge day number over a light
/// illustration, and the lunar date with can chi at the bottom.
class PaperCalendar extends StatelessWidget {
  final DateTime day;
  final List<Holiday> holidays;
  const PaperCalendar({super.key, required this.day, this.holidays = const []});

  static const red = Color(0xFFC62828);
  static const ink = Color(0xFF1D3557);

  /// Which illustration a day gets: the moon on Rằm and mùng Một, otherwise
  /// one of six scenes in turn.
  static int sceneFor(DateTime d, LunarDate l) {
    if (l.isFull || l.isFirst) return CalendarScene.moon;
    final dayOfYear = d.difference(DateTime(d.year)).inDays;
    return dayOfYear % 6;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final paper = dark ? const Color(0xFFEDE4D3) : const Color(0xFFFFFBF2);
    final l = LunarDate.fromSolar(day);
    final a = DayAlmanac.of(day);
    final festive = day.weekday == 7 || holidays.isNotEmpty;
    final numberColor = festive ? red : ink;
    final scene = sceneFor(day, l);
    final textScale = MediaQuery.textScalerOf(context);
    // The page has its own fixed typography; cap the scale so it keeps its shape.
    final capped = textScale.clamp(maxScaleFactor: 1.25);

    TextStyle style(double size, {FontWeight? w, Color? c, double? ls}) =>
        TextStyle(
          fontSize: size,
          fontWeight: w ?? FontWeight.w600,
          color: c ?? ink,
          letterSpacing: ls,
          height: 1.15,
        );

    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: capped),
      child: Semantics(
        label:
            'Tờ lịch: ${longDate(day)}, âm lịch ${lunarLongLabel(l)}, ngày ${a.dayCC}',
        container: true,
        child: ExcludeSemantics(
          child: Container(
            decoration: BoxDecoration(
              color: paper,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: .18),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Binding with two rings, then the month band.
                Container(
                  color: festive ? red : ink,
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 7),
                  child: Row(
                    children: [
                      const _Ring(),
                      Expanded(
                        child: Text(
                          'THÁNG ${day.month} · ${day.year}',
                          textAlign: TextAlign.center,
                          style: style(
                            16,
                            w: FontWeight.w700,
                            c: Colors.white,
                            ls: 1.5,
                          ),
                        ),
                      ),
                      const _Ring(),
                    ],
                  ),
                ),
                SizedBox(
                  height: 190,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CustomPaint(
                        key: ValueKey('scene-$scene'),
                        painter: CalendarScene(scene, numberColor),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Expanded(
                              child: FittedBox(
                                child: Text(
                                  '${day.day}',
                                  style: style(
                                    120,
                                    w: FontWeight.w800,
                                    c: numberColor,
                                  ).copyWith(height: 1),
                                ),
                              ),
                            ),
                            Text(
                              weekdayName(day).toUpperCase(),
                              style: style(
                                18,
                                w: FontWeight.w700,
                                c: numberColor,
                                ls: 2,
                              ),
                            ),
                            if (holidays.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text(
                                  holidays.map((h) => h.name).join(' · '),
                                  textAlign: TextAlign.center,
                                  style: style(15, c: red),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  height: 1.5,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: ink.withValues(alpha: .25),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
                  child: Row(
                    children: [
                      Column(
                        children: [
                          Text('ÂM LỊCH', style: style(12, ls: 1.2)),
                          Text(
                            '${l.day}',
                            style: style(
                              40,
                              w: FontWeight.w800,
                              c: l.isFull || l.isFirst ? red : ink,
                            ).copyWith(height: 1.05),
                          ),
                          Text(
                            'Tháng ${lunarMonthName(l.month)}${l.leap ? ' nhuận' : ''}',
                            style: style(13),
                          ),
                        ],
                      ),
                      Container(
                        width: 1.5,
                        height: 64,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: ink.withValues(alpha: .25),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Ngày ${a.dayCC}',
                              style: style(16, w: FontWeight.w700),
                            ),
                            Text(
                              'Tháng ${a.monthCC}',
                              style: style(14, w: FontWeight.w500),
                            ),
                            Text(
                              'Năm ${a.yearCC}',
                              style: style(14, w: FontWeight.w500),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              a.hoangDao
                                  ? 'Hoàng đạo · ${a.god.name}'
                                  : 'Hắc đạo · ${a.god.name}',
                              style: style(
                                14,
                                c: a.hoangDao ? const Color(0xFF2E7D32) : red,
                              ),
                            ),
                          ],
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
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring();
  @override
  Widget build(BuildContext context) => Container(
    width: 14,
    height: 14,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: const Color(0xFFFFFBF2),
      border: Border.all(color: Colors.black26, width: 2),
    ),
  );
}

/// Simple line-art scenes drawn faintly behind the day number.
class CalendarScene extends CustomPainter {
  static const mountains = 0,
      lotus = 1,
      bamboo = 2,
      sea = 3,
      blossom = 4,
      terraces = 5,
      moon = 6;
  static const names = [
    'Núi và mặt trời',
    'Hoa sen',
    'Rặng tre',
    'Biển và thuyền',
    'Hoa mai',
    'Ruộng bậc thang',
    'Trăng',
  ];

  final int scene;
  final Color tint;
  const CalendarScene(this.scene, this.tint);

  Paint _fill(Color c, double a) => Paint()..color = c.withValues(alpha: a);
  Paint _stroke(Color c, double a, double w) => Paint()
    ..color = c.withValues(alpha: a)
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round;

  static const _green = Color(0xFF2E7D5B);
  static const _sun = Color(0xFFE8A33D);
  static const _pink = Color(0xFFD8578A);
  static const _blue = Color(0xFF2A6F97);
  static const _gold = Color(0xFFE0B21B);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    switch (scene) {
      case mountains:
        canvas.drawCircle(Offset(w * .82, h * .3), h * .16, _fill(_sun, .28));
        for (final (i, a) in [(0, .12), (1, .18), (2, .26)].indexed) {
          final base = h * (.62 + i * .13);
          final p = Path()..moveTo(0, h);
          p.lineTo(0, base);
          for (var x = 0.0; x <= w; x += w / 6) {
            final peak = (x / w * 6 + i * 2) % 2 < 1 ? -h * .2 : h * .02;
            p.lineTo(x + w / 12, base + peak);
          }
          p
            ..lineTo(w, base)
            ..lineTo(w, h)
            ..close();
          canvas.drawPath(p, _fill(_green, a.$2));
        }
        for (final b in [Offset(w * .2, h * .2), Offset(w * .28, h * .14)]) {
          final p = Path()
            ..moveTo(b.dx - 8, b.dy)
            ..quadraticBezierTo(b.dx - 4, b.dy - 5, b.dx, b.dy)
            ..quadraticBezierTo(b.dx + 4, b.dy - 5, b.dx + 8, b.dy);
          canvas.drawPath(p, _stroke(tint, .35, 2));
        }
      case lotus:
        for (var i = 0; i < 4; i++) {
          final y = h * (.86 + i * .04);
          final p = Path()..moveTo(0, y);
          for (var x = 0.0; x <= w; x += 20) {
            p.lineTo(x, y + math.sin(x / 18 + i) * 2);
          }
          canvas.drawPath(p, _stroke(_blue, .18, 1.5));
        }
        for (final c in [Offset(w * .12, h * .86), Offset(w * .9, h * .84)]) {
          canvas.drawOval(
            Rect.fromCenter(center: c, width: w * .26, height: h * .12),
            _fill(_green, .22),
          );
        }
        void flower(Offset c, double r) {
          for (final ang in [-60.0, -30.0, 0.0, 30.0, 60.0]) {
            canvas.save();
            canvas.translate(c.dx, c.dy);
            canvas.rotate(ang * math.pi / 180);
            final p = Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(r * .55, -r * .6, 0, -r * 1.3)
              ..quadraticBezierTo(-r * .55, -r * .6, 0, 0);
            canvas.drawPath(p, _fill(_pink, ang == 0 ? .32 : .22));
            canvas.restore();
          }
        }
        canvas.drawLine(
          Offset(w * .16, h * .8),
          Offset(w * .16, h * .6),
          _stroke(_green, .3, 2.5),
        );
        flower(Offset(w * .16, h * .6), h * .17);
        canvas.drawLine(
          Offset(w * .85, h * .8),
          Offset(w * .86, h * .66),
          _stroke(_green, .3, 2),
        );
        flower(Offset(w * .86, h * .66), h * .11);
      case bamboo:
        void stalk(double x, double top, double width, double a) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(x, top, width, h - top),
              Radius.circular(width / 2),
            ),
            _fill(_green, a),
          );
          for (var y = top + 30; y < h; y += 34) {
            canvas.drawLine(
              Offset(x - 1, y),
              Offset(x + width + 1, y),
              _stroke(_green, a + .1, 2),
            );
          }
        }
        stalk(w * .05, h * .05, 9, .18);
        stalk(w * .12, h * .2, 7, .14);
        stalk(w * .88, h * .0, 9, .18);
        stalk(w * .94, h * .25, 7, .14);
        void leaf(Offset o, double ang, double len) {
          canvas.save();
          canvas.translate(o.dx, o.dy);
          canvas.rotate(ang);
          final p = Path()
            ..moveTo(0, 0)
            ..quadraticBezierTo(len / 2, -len * .18, len, 0)
            ..quadraticBezierTo(len / 2, len * .18, 0, 0);
          canvas.drawPath(p, _fill(_green, .22));
          canvas.restore();
        }
        for (final (o, a) in [
          (Offset(w * .08, h * .3), .4),
          (Offset(w * .08, h * .3), .9),
          (Offset(w * .14, h * .5), .2),
          (Offset(w * .9, h * .2), math.pi - .4),
          (Offset(w * .9, h * .2), math.pi - .9),
          (Offset(w * .95, h * .55), math.pi - .2),
        ]) {
          leaf(o, a, w * .12);
        }
      case sea:
        canvas.drawCircle(Offset(w * .15, h * .25), h * .13, _fill(_sun, .25));
        for (var i = 0; i < 4; i++) {
          final y = h * (.72 + i * .08);
          final p = Path()..moveTo(0, h);
          p.lineTo(0, y);
          for (var x = 0.0; x <= w; x += 8) {
            p.lineTo(x, y + math.sin(x / 26 + i * 1.3) * 5);
          }
          p
            ..lineTo(w, h)
            ..close();
          canvas.drawPath(p, _fill(_blue, .08 + i * .04));
        }
        final b = Offset(w * .8, h * .7);
        canvas.drawPath(
          Path()
            ..moveTo(b.dx - 26, b.dy)
            ..lineTo(b.dx + 26, b.dy)
            ..lineTo(b.dx + 18, b.dy + 10)
            ..lineTo(b.dx - 18, b.dy + 10)
            ..close(),
          _fill(tint, .3),
        );
        canvas.drawPath(
          Path()
            ..moveTo(b.dx, b.dy - 2)
            ..lineTo(b.dx, b.dy - 44)
            ..lineTo(b.dx + 22, b.dy - 8)
            ..close(),
          _fill(Color.lerp(_sun, Colors.red, .4)!, .3),
        );
      case blossom:
        final branch = Path()
          ..moveTo(w, h * .05)
          ..cubicTo(w * .82, h * .18, w * .78, h * .4, w * .62, h * .48);
        final twig = Path()
          ..moveTo(w * .8, h * .26)
          ..quadraticBezierTo(w * .74, h * .14, w * .66, h * .12);
        canvas.drawPath(branch, _stroke(const Color(0xFF6D4C41), .32, 4));
        canvas.drawPath(twig, _stroke(const Color(0xFF6D4C41), .28, 2.5));
        final left = Path()
          ..moveTo(0, h * .9)
          ..quadraticBezierTo(w * .1, h * .7, w * .2, h * .66);
        canvas.drawPath(left, _stroke(const Color(0xFF6D4C41), .28, 3));
        void flower(Offset c, double r) {
          for (var k = 0; k < 5; k++) {
            final ang = k * 2 * math.pi / 5;
            canvas.drawCircle(
              c + Offset(math.cos(ang), math.sin(ang)) * r * .55,
              r * .5,
              _fill(_gold, .35),
            );
          }
          canvas.drawCircle(c, r * .25, _fill(const Color(0xFFB0711A), .4));
        }
        for (final (c, r) in [
          (Offset(w * .9, h * .14), 11.0),
          (Offset(w * .78, h * .36), 9.0),
          (Offset(w * .66, h * .47), 10.0),
          (Offset(w * .7, h * .13), 8.0),
          (Offset(w * .1, h * .76), 9.0),
          (Offset(w * .19, h * .64), 8.0),
        ]) {
          flower(c, r);
        }
      case terraces:
        canvas.drawCircle(Offset(w * .84, h * .22), h * .12, _fill(_sun, .25));
        for (var i = 0; i < 5; i++) {
          final y = h * (.58 + i * .09);
          final p = Path()
            ..moveTo(0, y + 10)
            ..quadraticBezierTo(w * .3, y - 16, w * .55, y + 2)
            ..quadraticBezierTo(w * .8, y + 18, w, y - 4)
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close();
          canvas.drawPath(
            p,
            _fill(Color.lerp(_green, _gold, i.isEven ? .1 : .45)!, .1),
          );
          canvas.drawPath(
            Path()
              ..moveTo(0, y + 10)
              ..quadraticBezierTo(w * .3, y - 16, w * .55, y + 2)
              ..quadraticBezierTo(w * .8, y + 18, w, y - 4),
            _stroke(_green, .25, 1.5),
          );
        }
      case moon:
        canvas.drawCircle(Offset(w * .8, h * .3), h * .18, _fill(_gold, .28));
        canvas.drawCircle(Offset(w * .8, h * .3), h * .24, _fill(_gold, .08));
        void cloud(Offset c, double r, double a) {
          final p = _fill(_blue, a);
          canvas.drawCircle(c, r, p);
          canvas.drawCircle(c + Offset(r * .9, r * .25), r * .75, p);
          canvas.drawCircle(c + Offset(-r * .9, r * .3), r * .65, p);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(c.dx - r * 1.5, c.dy, r * 3.1, r * .9),
              Radius.circular(r * .45),
            ),
            p,
          );
        }
        cloud(Offset(w * .72, h * .44), 14, .14);
        cloud(Offset(w * .15, h * .74), 18, .12);
        for (final st in [
          Offset(w * .1, h * .15),
          Offset(w * .25, h * .32),
          Offset(w * .55, h * .08),
          Offset(w * .4, h * .2),
        ]) {
          canvas.drawCircle(st, 2.2, _fill(_gold, .5));
        }
    }
  }

  @override
  bool shouldRepaint(CalendarScene old) =>
      old.scene != scene || old.tint != tint;
}
