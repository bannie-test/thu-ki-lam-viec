import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Hand-drawn (vector) nature illustrations used across the nature style:
/// a sky that follows the time of day, the four seasons, leaves, hills and
/// small scenes for empty lists. Everything is painted, so it stays sharp at
/// any size and needs no image files.

// ------------------------------------------------------------- Palette ----

class Nature {
  static const leaf = Color(0xFF5B8C51);
  static const leafDark = Color(0xFF2F5D3A);
  static const leafLight = Color(0xFFA8C98E);
  static const moss = Color(0xFF7E9F5C);
  static const bark = Color(0xFF7A5A3E);
  static const sun = Color(0xFFF2B544);
  static const sunset = Color(0xFFE9825A);
  static const petal = Color(0xFFF3A6B5);
  static const blossom = Color(0xFFFFD6DE);
  static const apricot = Color(0xFFF6C744);
  static const water = Color(0xFF7FB7C9);
  static const mist = Color(0xFFE8EFE6);
  static const cream = Color(0xFFF8F5EC);
  static const night = Color(0xFF1F2D4A);
  static const autumn = Color(0xFFD9822B);
  static const rice = Color(0xFFE3C567);
}

enum DayPhase { dawn, day, dusk, night }

DayPhase phaseOf(DateTime t) {
  final h = t.hour;
  if (h >= 5 && h < 8) return DayPhase.dawn;
  if (h >= 8 && h < 17) return DayPhase.day;
  if (h >= 17 && h < 19) return DayPhase.dusk;
  return DayPhase.night;
}

enum Season {
  spring('Mùa xuân'),
  summer('Mùa hạ'),
  autumn('Mùa thu'),
  winter('Mùa đông');

  final String label;
  const Season(this.label);
}

/// Seasons as felt in Vietnam, by (lunar or solar) month.
Season seasonOfMonth(int month) => switch (month) {
  1 || 2 || 3 => Season.spring,
  4 || 5 || 6 => Season.summer,
  7 || 8 || 9 => Season.autumn,
  _ => Season.winter,
};

// ------------------------------------------------------------ Helpers ----

Paint _fill(Color c, [double a = 1]) => Paint()
  ..color = c.withValues(alpha: c.a * a)
  ..isAntiAlias = true;

Paint _line(Color c, double w, [double a = 1]) => Paint()
  ..color = c.withValues(alpha: c.a * a)
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = StrokeCap.round;

/// A leaf from [base] pointing at [angle] (radians), [len] long.
void drawLeaf(
  Canvas canvas,
  Offset base,
  double len,
  double angle,
  Color color, {
  double width = .42,
  bool vein = true,
  double alpha = 1,
}) {
  canvas.save();
  canvas.translate(base.dx, base.dy);
  canvas.rotate(angle);
  final p = Path()
    ..moveTo(0, 0)
    ..cubicTo(len * .25, -len * width, len * .75, -len * width, len, 0)
    ..cubicTo(len * .75, len * width * .8, len * .25, len * width * .8, 0, 0);
  canvas.drawPath(p, _fill(color, alpha));
  if (vein) {
    canvas.drawLine(
      Offset.zero,
      Offset(len * .9, 0),
      _line(Colors.white, math.max(1, len / 30), .35 * alpha),
    );
    for (var i = 1; i <= 3; i++) {
      final x = len * i / 4.2;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + len * .12, -len * width * .45),
        _line(Colors.white, math.max(.8, len / 45), .25 * alpha),
      );
    }
  }
  canvas.restore();
}

/// Five-petal flower (hoa mai, hoa đào).
void drawFlower(
  Canvas canvas,
  Offset c,
  double r,
  Color petal, {
  Color? heart,
  double alpha = 1,
  double turn = 0,
}) {
  for (var k = 0; k < 5; k++) {
    final a = turn + k * 2 * math.pi / 5;
    canvas.drawCircle(
      c + Offset(math.cos(a), math.sin(a)) * r * .55,
      r * .5,
      _fill(petal, alpha),
    );
  }
  canvas.drawCircle(c, r * .26, _fill(heart ?? Nature.sun, alpha));
}

/// Round tree: trunk and a cluster of canopy blobs.
void drawTree(
  Canvas canvas,
  Offset foot,
  double h,
  Color leaf, {
  double a = 1,
}) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(foot.dx - h * .05, foot.dy - h * .45, h * .1, h * .45),
      Radius.circular(h * .04),
    ),
    _fill(Nature.bark, a),
  );
  final top = foot - Offset(0, h * .62);
  for (final (dx, dy, r) in [
    (0.0, 0.0, .3),
    (-.2, .1, .22),
    (.2, .1, .22),
    (0.0, -.18, .2),
  ]) {
    canvas.drawCircle(top + Offset(dx * h, dy * h), r * h, _fill(leaf, a));
  }
  canvas.drawCircle(
    top + Offset(-h * .08, -h * .1),
    h * .09,
    _fill(Colors.white, .18 * a),
  );
}

void drawPine(Canvas canvas, Offset foot, double h, Color c, {double a = 1}) {
  canvas.drawRect(
    Rect.fromLTWH(foot.dx - h * .03, foot.dy - h * .15, h * .06, h * .15),
    _fill(Nature.bark, a),
  );
  for (var i = 0; i < 3; i++) {
    final w = h * (.42 - i * .1);
    final y = foot.dy - h * (.12 + i * .25);
    canvas.drawPath(
      Path()
        ..moveTo(foot.dx - w / 2, y)
        ..lineTo(foot.dx + w / 2, y)
        ..lineTo(foot.dx, y - h * .4)
        ..close(),
      _fill(c, a),
    );
  }
}

void drawCloud(Canvas canvas, Offset c, double r, Color color, [double a = 1]) {
  final p = _fill(color, a);
  canvas.drawCircle(c, r, p);
  canvas.drawCircle(c + Offset(r * .95, r * .25), r * .72, p);
  canvas.drawCircle(c + Offset(-r * .95, r * .3), r * .62, p);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTWH(c.dx - r * 1.55, c.dy, r * 3.2, r * .85),
      Radius.circular(r * .42),
    ),
    p,
  );
}

void drawBird(Canvas canvas, Offset c, double s, Color color) {
  canvas.drawPath(
    Path()
      ..moveTo(c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx - s * .5, c.dy - s * .6, c.dx, c.dy)
      ..quadraticBezierTo(c.dx + s * .5, c.dy - s * .6, c.dx + s, c.dy),
    _line(color, math.max(1.4, s / 5)),
  );
}

/// Rolling hill across the width with its top near [y].
Path hillPath(Size s, double y, double amp, double phase, {double waves = 1}) {
  final p = Path()..moveTo(0, s.height);
  p.lineTo(0, y);
  const steps = 40;
  for (var i = 0; i <= steps; i++) {
    final x = s.width * i / steps;
    p.lineTo(x, y - math.sin(i / steps * math.pi * waves * 2 + phase) * amp);
  }
  p
    ..lineTo(s.width, s.height)
    ..close();
  return p;
}

// --------------------------------------------------------------- Sky ----

/// Countryside landscape whose sky follows the time of day: sunrise, bright
/// day, sunset, and a moonlit night with stars and fireflies.
class SkyScene extends CustomPainter {
  final DayPhase phase;
  const SkyScene(this.phase);

  static List<Color> skyColors(DayPhase p) => switch (p) {
    DayPhase.dawn => const [Color(0xFFFFD9B8), Color(0xFFFBEFD9)],
    DayPhase.day => const [Color(0xFFAEDBEF), Color(0xFFEAF6F1)],
    DayPhase.dusk => const [Color(0xFFF0A27E), Color(0xFFF9D9B0)],
    DayPhase.night => const [Color(0xFF1B2747), Color(0xFF3A4C72)],
  };

  /// Text colour that reads well over the sky.
  static Color inkOn(DayPhase p) =>
      p == DayPhase.night ? Colors.white : const Color(0xFF233B2A);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final night = phase == DayPhase.night;
    final sky = skyColors(phase);
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: sky,
        ).createShader(Offset.zero & s),
    );

    // Sun or moon on the right, kept clear of the greeting on the left.
    final orb = switch (phase) {
      DayPhase.dawn => Offset(w * .82, h * .55),
      DayPhase.day => Offset(w * .84, h * .25),
      DayPhase.dusk => Offset(w * .8, h * .5),
      DayPhase.night => Offset(w * .85, h * .24),
    };
    final orbR = h * .13;
    if (night) {
      final rnd = math.Random(7);
      for (var i = 0; i < 26; i++) {
        canvas.drawCircle(
          Offset(rnd.nextDouble() * w, rnd.nextDouble() * h * .55),
          rnd.nextDouble() * 1.4 + .6,
          _fill(Colors.white, .5 + rnd.nextDouble() * .4),
        );
      }
      canvas.drawCircle(orb, orbR * 1.8, _fill(const Color(0xFFFFF3C4), .12));
      canvas.drawCircle(orb, orbR, _fill(const Color(0xFFFFF3C4)));
      canvas.drawCircle(
        orb + Offset(orbR * .45, -orbR * .2),
        orbR * .85,
        _fill(sky.first),
      );
    } else {
      final c = phase == DayPhase.day ? Nature.sun : Nature.sunset;
      canvas.drawCircle(orb, orbR * 2, _fill(c, .18));
      canvas.drawCircle(orb, orbR * 1.45, _fill(c, .25));
      canvas.drawCircle(orb, orbR, _fill(c));
    }

    // Clouds and birds.
    final cloud = night ? const Color(0xFF55688F) : Colors.white;
    drawCloud(
      canvas,
      Offset(w * .74, h * .13),
      h * .06,
      cloud,
      night ? .5 : .85,
    );
    drawCloud(
      canvas,
      Offset(w * .93, h * .5),
      h * .05,
      cloud,
      night ? .35 : .7,
    );
    if (!night) {
      final b = phase == DayPhase.dusk
          ? const Color(0xFF6B4B45)
          : const Color(0xFF51606A);
      drawBird(canvas, Offset(w * .7, h * .4), h * .035, b);
      drawBird(canvas, Offset(w * .75, h * .34), h * .028, b);
    }

    // Far mountains, middle hills, near field.
    Color tone(Color day, Color nightC) => night ? nightC : day;
    canvas.drawPath(
      hillPath(s, h * .62, h * .12, .6, waves: 1.4),
      _fill(tone(const Color(0xFFB9D3B6), const Color(0xFF34466B))),
    );
    canvas.drawPath(
      hillPath(s, h * .74, h * .07, 2.2, waves: 1.1),
      _fill(tone(const Color(0xFF8DB77E), const Color(0xFF2B3B59))),
    );
    // River.
    final river = Path()
      ..moveTo(w * .38, h)
      ..cubicTo(w * .48, h * .9, w * .3, h * .84, w * .46, h * .78)
      ..lineTo(w * .5, h * .78)
      ..cubicTo(w * .38, h * .86, w * .6, h * .92, w * .52, h)
      ..close();
    canvas.drawPath(
      hillPath(s, h * .84, h * .03, 1, waves: .8),
      _fill(tone(const Color(0xFF6E9E5F), const Color(0xFF223250))),
    );
    canvas.drawPath(
      river,
      _fill(tone(Nature.water, const Color(0xFF4D6694)), .85),
    );
    // Trees and a small house on the right.
    final treeC = tone(Nature.leafDark, const Color(0xFF1A2742));
    drawTree(canvas, Offset(w * .66, h * .86), h * .3, treeC);
    drawTree(canvas, Offset(w * .72, h * .88), h * .22, treeC, a: .9);
    drawTree(canvas, Offset(w * .95, h * .86), h * .26, treeC);
    final house = Offset(w * .83, h * .86);
    final hw = h * .16;
    canvas.drawRect(
      Rect.fromLTWH(house.dx - hw / 2, house.dy - hw * .6, hw, hw * .6),
      _fill(tone(const Color(0xFFF4E6CF), const Color(0xFF41507A))),
    );
    canvas.drawPath(
      Path()
        ..moveTo(house.dx - hw * .7, house.dy - hw * .55)
        ..lineTo(house.dx, house.dy - hw * 1.05)
        ..lineTo(house.dx + hw * .7, house.dy - hw * .55)
        ..close(),
      _fill(tone(const Color(0xFFB4553C), const Color(0xFF2A2F4C))),
    );
    canvas.drawRect(
      Rect.fromLTWH(
        house.dx - hw * .12,
        house.dy - hw * .32,
        hw * .24,
        hw * .2,
      ),
      _fill(night ? const Color(0xFFFFD873) : const Color(0xFF8B6A4B)),
    );
    if (night) {
      final rnd = math.Random(3);
      for (var i = 0; i < 9; i++) {
        final f = Offset(
          w * (.15 + rnd.nextDouble() * .75),
          h * (.72 + rnd.nextDouble() * .22),
        );
        canvas.drawCircle(f, 3.5, _fill(const Color(0xFFFFF08A), .25));
        canvas.drawCircle(f, 1.4, _fill(const Color(0xFFFFF08A), .9));
      }
    } else {
      // Grass tufts in the foreground.
      for (var i = 0; i < 12; i++) {
        final x = w * (i + .5) / 12;
        drawLeaf(
          canvas,
          Offset(x, h + 2),
          h * .1,
          -math.pi / 2 - .25,
          Nature.leaf,
          width: .2,
          vein: false,
          alpha: .7,
        );
        drawLeaf(
          canvas,
          Offset(x + 4, h + 2),
          h * .08,
          -math.pi / 2 + .3,
          Nature.moss,
          width: .2,
          vein: false,
          alpha: .7,
        );
      }
    }
  }

  @override
  bool shouldRepaint(SkyScene old) => old.phase != phase;
}

// ------------------------------------------------------------ Seasons ----

/// Banner art for a season: apricot and peach blossoms in spring, a lotus
/// pond in summer, falling leaves over ripe rice in autumn, pines and mist
/// in winter.
class SeasonScene extends CustomPainter {
  final Season season;
  final bool dark;
  const SeasonScene(this.season, {this.dark = false});

  static List<Color> background(Season s, bool dark) {
    if (dark) {
      return const [Color(0xFF26332B), Color(0xFF1E2621)];
    }
    return switch (s) {
      Season.spring => const [Color(0xFFFFF1F1), Color(0xFFF4F8EC)],
      Season.summer => const [Color(0xFFE6F4F1), Color(0xFFF3F8EC)],
      Season.autumn => const [Color(0xFFFFF1DE), Color(0xFFF8F1E3)],
      Season.winter => const [Color(0xFFEDF2F4), Color(0xFFF4F6F1)],
    };
  }

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: background(season, dark),
        ).createShader(Offset.zero & s),
    );
    final a = dark ? .55 : 1.0;
    switch (season) {
      case Season.spring:
        final branch = Path()
          ..moveTo(w, h * .05)
          ..cubicTo(w * .85, h * .2, w * .8, h * .45, w * .62, h * .55);
        canvas.drawPath(branch, _line(Nature.bark, h * .045, a));
        canvas.drawPath(
          Path()
            ..moveTo(w * .84, h * .3)
            ..quadraticBezierTo(w * .78, h * .12, w * .7, h * .1),
          _line(Nature.bark, h * .03, a),
        );
        final left = Path()
          ..moveTo(0, h * .7)
          ..quadraticBezierTo(w * .08, h * .5, w * .18, h * .46);
        canvas.drawPath(left, _line(Nature.bark, h * .035, a));
        for (final (c, r, col) in [
          (Offset(w * .9, h * .14), h * .09, Nature.apricot),
          (Offset(w * .8, h * .38), h * .075, Nature.petal),
          (Offset(w * .64, h * .53), h * .085, Nature.apricot),
          (Offset(w * .71, h * .1), h * .07, Nature.petal),
          (Offset(w * .1, h * .58), h * .07, Nature.petal),
          (Offset(w * .18, h * .45), h * .065, Nature.apricot),
        ]) {
          drawFlower(canvas, c, r, col, alpha: a, heart: Nature.autumn);
        }
        drawLeaf(
          canvas,
          Offset(w * .76, h * .43),
          h * .14,
          2.4,
          Nature.leaf,
          alpha: a,
        );
        final rnd = math.Random(11);
        for (var i = 0; i < 9; i++) {
          canvas.drawOval(
            Rect.fromCenter(
              center: Offset(
                w * (.3 + rnd.nextDouble() * .4),
                h * (.2 + rnd.nextDouble() * .7),
              ),
              width: h * .05,
              height: h * .03,
            ),
            _fill(Nature.petal, .6 * a),
          );
        }
        canvas.drawPath(
          hillPath(s, h * .92, h * .04, 0, waves: .7),
          _fill(Nature.leafLight, .55 * a),
        );
      case Season.summer:
        canvas.drawRect(
          Rect.fromLTWH(0, h * .62, w, h * .38),
          _fill(Nature.water, .35 * a),
        );
        for (var i = 0; i < 3; i++) {
          final y = h * (.7 + i * .09);
          final p = Path()..moveTo(0, y);
          for (var x = 0.0; x <= w; x += 6) {
            p.lineTo(x, y + math.sin(x / 14 + i) * 2);
          }
          canvas.drawPath(p, _line(Colors.white, 1.4, .6 * a));
        }
        for (final (c, r) in [
          (Offset(w * .12, h * .76), h * .16),
          (Offset(w * .32, h * .88), h * .12),
          (Offset(w * .86, h * .8), h * .17),
          (Offset(w * .66, h * .92), h * .1),
        ]) {
          canvas.drawOval(
            Rect.fromCenter(center: c, width: r * 2.4, height: r * 1),
            _fill(Nature.leaf, .9 * a),
          );
          canvas.drawLine(
            c,
            c + Offset(r * 1.1, -r * .2),
            _line(Nature.leafDark, 1.5, a),
          );
        }
        void lotus(Offset c, double r) {
          canvas.drawLine(
            c + Offset(0, r * .4),
            c + Offset(0, r * 2.4),
            _line(Nature.leafDark, r * .12, a),
          );
          for (final ang in [-1.0, -.5, 0.0, .5, 1.0]) {
            canvas.save();
            canvas.translate(c.dx, c.dy + r * .4);
            canvas.rotate(ang * .7);
            final p = Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(r * .55, -r * .6, 0, -r * 1.35)
              ..quadraticBezierTo(-r * .55, -r * .6, 0, 0);
            canvas.drawPath(
              p,
              _fill(ang == 0 ? const Color(0xFFEC8FA6) : Nature.petal, a),
            );
            canvas.restore();
          }
        }
        lotus(Offset(w * .18, h * .4), h * .16);
        lotus(Offset(w * .8, h * .44), h * .13);
        // Dragonfly.
        final d = Offset(w * .55, h * .3);
        canvas.drawLine(
          d,
          d + Offset(h * .16, h * .02),
          _line(Nature.leafDark, 2.4, a),
        );
        for (final sy in [-1.0, 1.0]) {
          canvas.drawOval(
            Rect.fromCenter(
              center: d + Offset(h * .04, sy * h * .05),
              width: h * .07,
              height: h * .1,
            ),
            _fill(Colors.white, .7 * a),
          );
        }
        canvas.drawCircle(
          Offset(w * .88, h * .14),
          h * .09,
          _fill(Nature.sun, .7 * a),
        );
      case Season.autumn:
        canvas.drawPath(
          hillPath(s, h * .76, h * .04, 1, waves: .6),
          _fill(Nature.rice, .75 * a),
        );
        for (var i = 0; i < 26; i++) {
          final x = w * (i + .5) / 26;
          canvas.drawLine(
            Offset(x, h),
            Offset(x + 4, h * .8),
            _line(const Color(0xFFC9A33E), 1.6, a),
          );
          canvas.drawCircle(Offset(x + 5, h * .79), 2.2, _fill(Nature.rice, a));
        }
        final rnd = math.Random(5);
        for (var i = 0; i < 12; i++) {
          drawLeaf(
            canvas,
            Offset(w * rnd.nextDouble(), h * (.05 + rnd.nextDouble() * .6)),
            h * (.08 + rnd.nextDouble() * .06),
            rnd.nextDouble() * math.pi * 2,
            [Nature.autumn, const Color(0xFFC0532F), Nature.apricot][i % 3],
            alpha: .9 * a,
          );
        }
        canvas.drawCircle(
          Offset(w * .85, h * .2),
          h * .12,
          _fill(const Color(0xFFF7D58A), .9 * a),
        );
        drawTree(canvas, Offset(w * .1, h * .82), h * .5, Nature.autumn, a: a);
      case Season.winter:
        for (var i = 0; i < 3; i++) {
          canvas.drawPath(
            hillPath(s, h * (.55 + i * .14), h * .05, i * 1.7, waves: .9),
            _fill(const Color(0xFFB7C8C2), (.35 + i * .2) * a),
          );
        }
        for (final (x, hh) in [(.08, .6), (.16, .45), (.88, .55), (.95, .4)]) {
          drawPine(canvas, Offset(w * x, h), h * hh, Nature.leafDark, a: a);
        }
        for (var i = 0; i < 3; i++) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(
                w * (.2 + i * .18),
                h * (.45 + i * .1),
                w * .35,
                h * .05,
              ),
              Radius.circular(h * .03),
            ),
            _fill(Colors.white, .55 * a),
          );
        }
        // Plum branch with white blossoms.
        final b = Path()
          ..moveTo(w * .62, 0)
          ..quadraticBezierTo(w * .6, h * .2, w * .7, h * .35);
        canvas.drawPath(b, _line(Nature.bark, h * .03, a));
        for (final c in [
          Offset(w * .61, h * .12),
          Offset(w * .66, h * .26),
          Offset(w * .7, h * .35),
        ]) {
          drawFlower(
            canvas,
            c,
            h * .055,
            Colors.white,
            alpha: a,
            heart: Nature.petal,
          );
        }
    }
  }

  @override
  bool shouldRepaint(SeasonScene old) =>
      old.season != season || old.dark != dark;
}

// ---------------------------------------------------- Page decorations ----

/// Very faint hills along the bottom and a leafy branch in the top corner,
/// painted behind page content.
class HillsBackdrop extends CustomPainter {
  final Color tint;
  final bool dark;
  const HillsBackdrop(this.tint, {this.dark = false});

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final a = dark ? .5 : 1.0;
    canvas.drawPath(
      hillPath(s, h - 120, 18, .4, waves: 1.2),
      _fill(tint, .06 * a),
    );
    canvas.drawPath(
      hillPath(s, h - 70, 14, 2.1, waves: .9),
      _fill(tint, .08 * a),
    );
    // Branch with leaves, top right.
    final branch = Path()
      ..moveTo(w + 10, 30)
      ..quadraticBezierTo(w - 60, 40, w - 120, 110);
    canvas.drawPath(branch, _line(tint, 2.5, .12 * a));
    for (final (t, ang, len) in [
      (.15, 2.3, 34.0),
      (.35, 1.3, 30.0),
      (.55, 2.6, 28.0),
      (.75, 1.6, 26.0),
      (.95, 2.4, 22.0),
    ]) {
      final m = branch.computeMetrics().first;
      final p = m.getTangentForOffset(m.length * t)!.position;
      drawLeaf(canvas, p, len, ang, tint, alpha: .12 * a, vein: false);
    }
  }

  @override
  bool shouldRepaint(HillsBackdrop old) => old.tint != tint || old.dark != dark;
}

/// One large leaf, used as a watermark on cards.
class LeafWatermark extends CustomPainter {
  final Color color;
  final double alpha;
  const LeafWatermark(this.color, {this.alpha = .1});

  @override
  void paint(Canvas canvas, Size s) {
    drawLeaf(
      canvas,
      Offset(s.width * .98, s.height * 1.05),
      s.height * 1.1,
      -2.4,
      color,
      alpha: alpha,
    );
    drawLeaf(
      canvas,
      Offset(s.width * .98, s.height * 1.05),
      s.height * .7,
      -1.9,
      color,
      alpha: alpha * .8,
    );
  }

  @override
  bool shouldRepaint(LeafWatermark old) =>
      old.color != color || old.alpha != alpha;
}

/// A small sprig with three leaves, used as a section icon.
class SprigPainter extends CustomPainter {
  final Color color;
  const SprigPainter(this.color);

  @override
  void paint(Canvas canvas, Size s) {
    final h = s.height;
    final stem = Path()
      ..moveTo(s.width * .2, h * .95)
      ..quadraticBezierTo(s.width * .45, h * .55, s.width * .8, h * .1);
    canvas.drawPath(stem, _line(color, h * .07));
    drawLeaf(
      canvas,
      Offset(s.width * .38, h * .65),
      h * .42,
      -2.3,
      color,
      vein: false,
    );
    drawLeaf(
      canvas,
      Offset(s.width * .55, h * .42),
      h * .42,
      -.6,
      color,
      vein: false,
    );
    drawLeaf(
      canvas,
      Offset(s.width * .78, h * .12),
      h * .32,
      -1.3,
      color,
      vein: false,
    );
  }

  @override
  bool shouldRepaint(SprigPainter old) => old.color != color;
}

/// Little scenes for empty lists.
enum EmptyArt { sprout, lotus, hammock }

class EmptyScene extends CustomPainter {
  final EmptyArt art;
  final Color tint;
  const EmptyScene(this.art, this.tint);

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    canvas.drawCircle(Offset(w / 2, h / 2), w * .48, _fill(tint, .12));
    switch (art) {
      case EmptyArt.sprout:
        final pot = Path()
          ..moveTo(w * .3, h * .62)
          ..lineTo(w * .7, h * .62)
          ..lineTo(w * .63, h * .86)
          ..lineTo(w * .37, h * .86)
          ..close();
        canvas.drawPath(pot, _fill(const Color(0xFFC9714C)));
        canvas.drawRect(
          Rect.fromLTWH(w * .27, h * .58, w * .46, h * .07),
          _fill(const Color(0xFFB25E3D)),
        );
        canvas.drawLine(
          Offset(w * .5, h * .58),
          Offset(w * .5, h * .34),
          _line(Nature.leafDark, w * .035),
        );
        drawLeaf(canvas, Offset(w * .5, h * .38), w * .24, -2.6, Nature.leaf);
        drawLeaf(canvas, Offset(w * .5, h * .36), w * .26, -.5, Nature.leaf);
        canvas.drawCircle(Offset(w * .78, h * .24), w * .08, _fill(Nature.sun));
      case EmptyArt.lotus:
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * .5, h * .72),
            width: w * .8,
            height: h * .2,
          ),
          _fill(Nature.water, .6),
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * .32, h * .7),
            width: w * .34,
            height: h * .12,
          ),
          _fill(Nature.leaf),
        );
        for (final ang in [-1.0, -.5, 0.0, .5, 1.0]) {
          canvas.save();
          canvas.translate(w * .58, h * .66);
          canvas.rotate(ang * .7);
          final r = w * .2;
          canvas.drawPath(
            Path()
              ..moveTo(0, 0)
              ..quadraticBezierTo(r * .55, -r * .6, 0, -r * 1.35)
              ..quadraticBezierTo(-r * .55, -r * .6, 0, 0),
            _fill(ang == 0 ? const Color(0xFFEC8FA6) : Nature.petal),
          );
          canvas.restore();
        }
      case EmptyArt.hammock:
        drawTree(canvas, Offset(w * .18, h * .86), h * .6, Nature.leaf);
        drawTree(canvas, Offset(w * .82, h * .86), h * .6, Nature.leaf);
        canvas.drawPath(
          Path()
            ..moveTo(w * .2, h * .52)
            ..quadraticBezierTo(w * .5, h * .8, w * .8, h * .52),
          _line(const Color(0xFFD9A05B), w * .06),
        );
        canvas.drawCircle(Offset(w * .66, h * .2), w * .07, _fill(Nature.sun));
    }
  }

  @override
  bool shouldRepaint(EmptyScene old) => old.art != art || old.tint != tint;
}
