import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import 'art.dart';

export 'art.dart';
export '../../theme/app_theme.dart' show leafRadius;

/// Soft hills and a branch painted behind a page.
class NatureBackdrop extends StatelessWidget {
  final Widget child;
  const NatureBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: HillsBackdrop(
                theme.colorScheme.primary,
                dark: theme.brightness == Brightness.dark,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// A rounded picture card painted with [painter], with [child] on top.
class SceneCard extends StatelessWidget {
  final CustomPainter painter;
  final double? height;
  final Widget? child;
  final EdgeInsetsGeometry padding;
  const SceneCard({
    super.key,
    required this.painter,
    this.height,
    this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 16),
  });

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(look.radius + 4),
      child: SizedBox(
        height: height,
        child: Stack(
          fit: height == null ? StackFit.loose : StackFit.expand,
          children: [
            Positioned.fill(child: CustomPaint(painter: painter)),
            Padding(padding: padding, child: child ?? const SizedBox()),
          ],
        ),
      ),
    );
  }
}

/// Little illustration for an empty list.
class EmptyArtwork extends StatelessWidget {
  final EmptyArt art;
  final double size;
  const EmptyArtwork(this.art, {super.key, this.size = 76});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: EmptyScene(art, Theme.of(context).colorScheme.primary),
    ),
  );
}

/// Icon sitting in a leaf-shaped badge, used for section titles.
class LeafIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const LeafIcon(this.icon, {super.key, required this.color, this.size = 38});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: leafRadius(size),
    ),
    child: Icon(icon, color: color, size: size * .6),
  );
}

/// A small three-leaf sprig.
class Sprig extends StatelessWidget {
  final Color? color;
  final double size;
  const Sprig({super.key, this.color, this.size = 22});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(
      painter: SprigPainter(
        color ?? Theme.of(context).colorScheme.primary.withValues(alpha: .55),
      ),
    ),
  );
}
