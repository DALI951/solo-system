import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';

/// Atmospheric Monarch HUD canvas: deep radial void + precision dot-matrix grid
/// + subtle slow holographic scanline sweep (freezes automatically in Stable HUD mode).
class HolographicBackdrop extends StatefulWidget {
  const HolographicBackdrop({
    super.key,
    required this.child,
    this.showScanline = true,
  });

  final Widget child;
  final bool showScanline;

  @override
  State<HolographicBackdrop> createState() => _HolographicBackdropState();
}

class _HolographicBackdropState extends State<HolographicBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final reduced = solo.reducedMotion || MediaQuery.disableAnimationsOf(context);
    if (reduced && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!reduced && widget.showScanline && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.35),
                radius: 1.15,
                colors: [
                  solo.accent.withValues(alpha: 0.11),
                  solo.obsidian,
                  solo.voidBg,
                ],
                stops: const [0.0, 0.48, 1.0],
              ),
            ),
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (_, _) => CustomPaint(
                painter: _HudAtmospherePainter(
                  accent: solo.accent,
                  sweepProgress: (reduced || !widget.showScanline) ? -1.0 : _ctrl.value,
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _HudAtmospherePainter extends CustomPainter {
  _HudAtmospherePainter({
    required this.accent,
    required this.sweepProgress,
  });

  final Color accent;
  final double sweepProgress;

  @override
  void paint(Canvas canvas, Size size) {
    // Subtle precision dot-matrix grid
    final dotPaint = Paint()
      ..color = accent.withValues(alpha: 0.055)
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.2;

    const step = 28.0;
    for (double y = 14; y < size.height; y += step) {
      for (double x = 14; x < size.width; x += step) {
        canvas.drawPoints(PointMode.points, [Offset(x, y)], dotPaint);
      }
    }

    // Slow translucent holographic scanline sweep
    if (sweepProgress >= 0) {
      final y = sweepProgress * (size.height + 160) - 80;
      final rect = Rect.fromLTWH(0, y - 48, size.width, 96);
      final sweepPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            accent.withValues(alpha: 0.045),
            accent.withValues(alpha: 0.09),
            Colors.transparent,
          ],
          stops: const [0.0, 0.45, 0.52, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, sweepPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HudAtmospherePainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.sweepProgress != sweepProgress;
}

/// Signature chamfered Solo Leveling System Window container with precision
/// corner reticles, top specular edge, and controlled neon plasma glow.
class SystemWindowCard extends StatelessWidget {
  const SystemWindowCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(15),
    this.margin,
    this.accentColor,
    this.chamfer = 14,
    this.highlighted = false,
    this.fillAlpha = 0.90,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final Color? accentColor;
  final double chamfer;
  final bool highlighted;
  final double fillAlpha;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final accent = accentColor ?? solo.accent;

    return Container(
      margin: margin,
      child: CustomPaint(
        painter: _SystemWindowPainter(
          fillColor: solo.panel.withValues(alpha: fillAlpha),
          borderColor: highlighted
              ? accent.withValues(alpha: 0.78)
              : accent.withValues(alpha: 0.28),
          bracketColor: accent.withValues(alpha: highlighted ? 1.0 : 0.72),
          specularColor: Colors.white.withValues(alpha: highlighted ? 0.22 : 0.10),
          chamfer: chamfer,
          glow: highlighted,
        ),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class _SystemWindowPainter extends CustomPainter {
  _SystemWindowPainter({
    required this.fillColor,
    required this.borderColor,
    required this.bracketColor,
    required this.specularColor,
    required this.chamfer,
    required this.glow,
  });

  final Color fillColor;
  final Color borderColor;
  final Color bracketColor;
  final Color specularColor;
  final double chamfer;
  final bool glow;

  Path _buildChamferPath(Size size) {
    final c = chamfer.clamp(4.0, math.min(size.width, size.height) * 0.25);
    const r = 6.0;
    return Path()
      ..moveTo(r, 0)
      ..lineTo(size.width - c, 0)
      ..lineTo(size.width, c)
      ..lineTo(size.width, size.height - r)
      ..quadraticBezierTo(size.width, size.height, size.width - r, size.height)
      ..lineTo(c, size.height)
      ..lineTo(0, size.height - c)
      ..lineTo(0, r)
      ..quadraticBezierTo(0, 0, r, 0)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final path = _buildChamferPath(size);

    if (glow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = bracketColor.withValues(alpha: 0.22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 10),
      );
    }

    // Subtle vertical depth gradient inside window
    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          fillColor,
          Color.lerp(fillColor, Colors.black, 0.28)!,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, fillPaint);

    // Outer perimeter hairline
    canvas.drawPath(
      path,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1,
    );

    // Top specular glass highlight
    canvas.drawLine(
      Offset(12, 1),
      Offset(size.width - chamfer - 4, 1),
      Paint()
        ..color = specularColor
        ..strokeWidth = 1.0,
    );

    // Precision L-reticle brackets (top-left & bottom-right)
    final bPaint = Paint()
      ..color = bracketColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.square;

    const len = 12.0;
    // Top-left reticle
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 2)
        ..lineTo(2, 0)
        ..lineTo(len, 0),
      bPaint,
    );
    // Top-right chamfer highlight tick
    canvas.drawLine(
      Offset(size.width - chamfer, 0),
      Offset(size.width, chamfer),
      bPaint,
    );
    // Bottom-right reticle
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width - 2, size.height)
        ..lineTo(size.width, size.height - 2)
        ..lineTo(size.width, size.height - len),
      bPaint,
    );
    // Bottom-left chamfer highlight tick
    canvas.drawLine(
      Offset(0, size.height - chamfer),
      Offset(chamfer, size.height),
      bPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _SystemWindowPainter old) =>
      old.fillColor != fillColor ||
      old.borderColor != borderColor ||
      old.bracketColor != bracketColor ||
      old.chamfer != chamfer ||
      old.glow != glow;
}

/// Tactile first-millimeter spring-press CTA button with layered haptics & neon bevel.
class TactileSystemButton extends StatefulWidget {
  const TactileSystemButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.accentColor,
    this.filled = true,
    this.compact = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? accentColor;
  final bool filled;
  final bool compact;
  final bool loading;

  @override
  State<TactileSystemButton> createState() => _TactileSystemButtonState();
}

class _TactileSystemButtonState extends State<TactileSystemButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final accent = widget.accentColor ?? solo.accent;
    final enabled = widget.onPressed != null && !widget.loading;
    final dur = solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 110);

    return GestureDetector(
      onTapDown: enabled
          ? (_) {
              setState(() => _pressed = true);
              if (solo.hapticsEnabled) HapticFeedback.selectionClick();
            }
          : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: () {
        if (_pressed) setState(() => _pressed = false);
      },
      child: AnimatedScale(
        scale: _pressed ? 0.965 : 1.0,
        duration: dur,
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: dur,
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 14 : 18,
            vertical: widget.compact ? 10 : 14,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(13),
            gradient: widget.filled
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: enabled
                        ? [
                            accent.withValues(alpha: _pressed ? 0.38 : 0.28),
                            accent.withValues(alpha: _pressed ? 0.20 : 0.12),
                          ]
                        : [Colors.white10, Colors.white10],
                  )
                : null,
            color: widget.filled ? null : solo.obsidian.withValues(alpha: 0.72),
            border: Border.all(
              color: enabled
                  ? accent.withValues(alpha: _pressed ? 1.0 : (widget.filled ? 0.92 : 0.55))
                  : Colors.white12,
              width: widget.filled ? 1.4 : 1.1,
            ),
            boxShadow: (widget.filled && enabled)
                ? [
                    BoxShadow(
                      color: accent.withValues(alpha: _pressed ? 0.36 : 0.20),
                      blurRadius: _pressed ? 18 : 12,
                      spreadRadius: 0,
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.loading) ...[
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2.2, color: accent),
                ),
                const SizedBox(width: 9),
              ] else if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: widget.compact ? 16 : 18,
                  color: enabled ? (widget.filled ? Colors.white : accent) : SoloColors.textDim,
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SoloText.display(
                    widget.compact ? 13 : 15,
                    color: enabled ? Colors.white : SoloColors.textDim,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Animated Hexagonal Hunter Rank Crest (`E` .. `S` .. `NATIONAL` .. `MONARCH`).
class HexRankCrest extends StatefulWidget {
  const HexRankCrest({
    super.key,
    required this.rankLetter,
    required this.color,
    this.size = 54,
    this.animate = true,
  });

  final String rankLetter;
  final Color color;
  final double size;
  final bool animate;

  @override
  State<HexRankCrest> createState() => _HexRankCrestState();
}

class _HexRankCrestState extends State<HexRankCrest> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    if (widget.animate) _ctrl.repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = context.solo.reducedMotion || MediaQuery.disableAnimationsOf(context);
    if (reduced && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!reduced && widget.animate && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, _) => CustomPaint(
            painter: _HexRankPainter(
              color: widget.color,
              rotation: reduced ? 0.0 : _ctrl.value * 2 * math.pi,
            ),
            child: Center(
              child: Text(
                widget.rankLetter,
                style: SoloText.display(
                  widget.size * 0.42,
                  color: Colors.white,
                  letterSpacing: 0.5,
                  height: 1.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HexRankPainter extends CustomPainter {
  _HexRankPainter({required this.color, required this.rotation});
  final Color color;
  final double rotation;

  Path _hexPath(Offset center, double r) {
    final p = Path();
    for (int i = 0; i < 6; i++) {
      final a = (math.pi / 3) * i - math.pi / 2;
      final pt = Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a));
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    return p..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outerR = size.width * 0.47;
    final hexR = size.width * 0.39;

    // Rotating segmented orbital arcs
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    final arcPaint = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: outerR),
        i * (2 * math.pi / 3),
        math.pi / 3,
        false,
        arcPaint,
      );
    }
    canvas.restore();

    final hex = _hexPath(center, hexR);
    canvas.drawPath(
      hex,
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 8),
    );
    canvas.drawPath(
      hex,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: 0.42),
            color.withValues(alpha: 0.14),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: hexR)),
    );
    canvas.drawPath(
      hex,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _HexRankPainter old) =>
      old.color != color || old.rotation != rotation;
}

/// Segmented glowing radial progress gauge (Readiness %, Rest Countdown, Dungeon Gate).
class ReadinessGauge extends StatelessWidget {
  const ReadinessGauge({
    super.key,
    required this.progress,
    required this.centerText,
    required this.subText,
    this.color,
    this.size = 92,
    this.strokeWidth = 7,
  });

  final double progress;
  final String centerText;
  final String subText;
  final Color? color;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final accent = color ?? solo.accent;
    final clamped = progress.clamp(0.0, 1.0);

    return SizedBox(
      width: size,
      height: size,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: clamped),
          duration: solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
          builder: (_, val, _) => CustomPaint(
            painter: _RadialGaugePainter(
              progress: val,
              color: accent,
              strokeWidth: strokeWidth,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    centerText,
                    style: SoloText.mono(size * 0.21, color: Colors.white, height: 1.0),
                  ),
                  if (subText.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subText,
                      style: SoloText.label(size * 0.105, color: accent, letterSpacing: 1.0),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RadialGaugePainter extends CustomPainter {
  _RadialGaugePainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });

  final double progress;
  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth * 2) / 2;

    // Fine background tick ring
    final tickPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.12)
      ..strokeWidth = 1.2;
    for (int i = 0; i < 24; i++) {
      final a = (2 * math.pi / 24) * i - math.pi / 2;
      final r1 = radius - strokeWidth * 0.85;
      final r2 = radius - strokeWidth * 0.45;
      canvas.drawLine(
        Offset(center.dx + r1 * math.cos(a), center.dy + r1 * math.sin(a)),
        Offset(center.dx + r2 * math.cos(a), center.dy + r2 * math.sin(a)),
        tickPaint,
      );
    }

    // Track arc
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: 0.15)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress <= 0.005) return;
    final sweep = 2 * math.pi * progress;

    // Outer neon bloom
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );

    // Crisp foreground arc
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // Bright tip beacon
    final tipA = -math.pi / 2 + sweep;
    final tip = Offset(center.dx + radius * math.cos(tipA), center.dy + radius * math.sin(tipA));
    canvas.drawCircle(tip, strokeWidth * 0.46, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant _RadialGaugePainter old) =>
      old.progress != progress || old.color != color || old.strokeWidth != strokeWidth;
}

/// 5-Axis Hunter Attribute Radar Chart (`STR / VIT / AGI / END / FOC`).
class HunterRadarChart extends StatelessWidget {
  const HunterRadarChart({
    super.key,
    required this.values,
    required this.labels,
    this.size = 216,
  });

  /// Normalized 0.0..1.0 values (length 5).
  final List<double> values;
  final List<String> labels;
  final double size;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return SizedBox(
      width: size,
      height: size,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 650),
          curve: Curves.easeOutCubic,
          builder: (_, anim, _) => CustomPaint(
            painter: _RadarChartPainter(
              values: values.map((v) => (v.clamp(0.08, 1.0)) * anim).toList(),
              labels: labels,
              accent: solo.accent,
              secondary: solo.secondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _RadarChartPainter extends CustomPainter {
  _RadarChartPainter({
    required this.values,
    required this.labels,
    required this.accent,
    required this.secondary,
  });

  final List<double> values;
  final List<String> labels;
  final Color accent;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final count = values.length;
    if (count < 3) return;
    final center = Offset(size.width / 2, size.height / 2);
    final maxR = size.width * 0.34;

    final gridPaint = Paint()
      ..color = accent.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // 4 concentric polygons
    for (int ring = 1; ring <= 4; ring++) {
      final r = maxR * (ring / 4);
      final p = Path();
      for (int i = 0; i < count; i++) {
        final a = (2 * math.pi / count) * i - math.pi / 2;
        final pt = Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a));
        if (i == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(p..close(), gridPaint);
    }

    // Spokes + axis labels
    for (int i = 0; i < count; i++) {
      final a = (2 * math.pi / count) * i - math.pi / 2;
      final end = Offset(center.dx + maxR * math.cos(a), center.dy + maxR * math.sin(a));
      canvas.drawLine(center, end, gridPaint);

      if (i < labels.length) {
        final labelR = maxR + 22;
        final lp = Offset(center.dx + labelR * math.cos(a), center.dy + labelR * math.sin(a));
        final tp = TextPainter(
          text: TextSpan(
            text: labels[i],
            style: SoloText.label(10.5, color: SoloColors.textMain, letterSpacing: 1.0),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(lp.dx - tp.width / 2, lp.dy - tp.height / 2));
      }
    }

    // Athlete data polygon
    final poly = Path();
    final pts = <Offset>[];
    for (int i = 0; i < count; i++) {
      final a = (2 * math.pi / count) * i - math.pi / 2;
      final r = maxR * values[i].clamp(0.05, 1.0);
      final pt = Offset(center.dx + r * math.cos(a), center.dy + r * math.sin(a));
      pts.add(pt);
      if (i == 0) {
        poly.moveTo(pt.dx, pt.dy);
      } else {
        poly.lineTo(pt.dx, pt.dy);
      }
    }
    poly.close();

    canvas.drawPath(
      poly,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: 0.42),
            secondary.withValues(alpha: 0.16),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: maxR)),
    );
    canvas.drawPath(
      poly,
      Paint()
        ..color = accent.withValues(alpha: 0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      poly,
      Paint()
        ..color = accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    for (final pt in pts) {
      canvas.drawCircle(pt, 3.6, Paint()..color = accent);
      canvas.drawCircle(pt, 1.8, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarChartPainter old) =>
      old.accent != accent || old.secondary != secondary || old.values.toString() != values.toString();
}

/// 12-week Strava/GitHub-style glowing Activity Consistency Heatmap (84 days).
class ActivityHeatmapGrid extends StatelessWidget {
  const ActivityHeatmapGrid({
    super.key,
    required this.dailyRepsMap,
  });

  /// Map of `YYYY-MM-DD` -> total reps logged that day.
  final Map<String, int> dailyRepsMap;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return SizedBox(
      height: 108,
      width: double.infinity,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _HeatmapPainter(
            dailyRepsMap: dailyRepsMap,
            accent: solo.accent,
            emptyColor: solo.obsidian,
          ),
        ),
      ),
    );
  }
}

class _HeatmapPainter extends CustomPainter {
  _HeatmapPainter({
    required this.dailyRepsMap,
    required this.accent,
    required this.emptyColor,
  });

  final Map<String, int> dailyRepsMap;
  final Color accent;
  final Color emptyColor;

  String _isoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void paint(Canvas canvas, Size size) {
    const weeks = 12;
    const days = 7;
    const gap = 4.0;
    final cellW = (size.width - gap * (weeks - 1)) / weeks;
    final cellH = (size.height - gap * (days - 1)) / days;
    final cell = math.min(cellW, cellH);
    final totalW = weeks * cell + (weeks - 1) * gap;
    final startX = (size.width - totalW) / 2;

    final today = DateTime.now();
    final todayKey = _isoDate(today);
    final startDate = today.subtract(const Duration(days: weeks * days - 1));

    for (int col = 0; col < weeks; col++) {
      for (int row = 0; row < days; row++) {
        final d = startDate.add(Duration(days: col * 7 + row));
        final key = _isoDate(d);
        final reps = dailyRepsMap[key] ?? 0;

        Color fill;
        if (reps <= 0) {
          fill = emptyColor;
        } else if (reps < 40) {
          fill = accent.withValues(alpha: 0.28);
        } else if (reps < 90) {
          fill = accent.withValues(alpha: 0.54);
        } else if (reps < 160) {
          fill = accent.withValues(alpha: 0.78);
        } else {
          fill = accent;
        }

        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(startX + col * (cell + gap), row * (cell + gap), cell, cell),
          const Radius.circular(3.5),
        );
        canvas.drawRRect(rect, Paint()..color = fill);

        if (key == todayKey) {
          canvas.drawRRect(
            rect,
            Paint()
              ..color = Colors.white.withValues(alpha: 0.85)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2,
          );
        } else if (reps <= 0) {
          canvas.drawRRect(
            rect,
            Paint()
              ..color = accent.withValues(alpha: 0.12)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.7,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HeatmapPainter old) =>
      old.accent != accent || old.dailyRepsMap.length != dailyRepsMap.length;
}

/// 7-Bar Session Volume Telemetry Chart (`CustomPainter`).
class VolumeBarChart extends StatelessWidget {
  const VolumeBarChart({
    super.key,
    required this.bars,
  });

  /// List of `(shortLabel, value)` pairs.
  final List<(String, int)> bars;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    return SizedBox(
      height: 118,
      width: double.infinity,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _VolumeBarsPainter(
            bars: bars,
            accent: solo.accent,
            secondary: solo.secondary,
          ),
        ),
      ),
    );
  }
}

class _VolumeBarsPainter extends CustomPainter {
  _VolumeBarsPainter({
    required this.bars,
    required this.accent,
    required this.secondary,
  });

  final List<(String, int)> bars;
  final Color accent;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty) return;
    final maxVal = bars.fold<int>(20, (m, e) => e.$2 > m ? e.$2 : m);
    final plotH = size.height - 34;
    final slotW = size.width / bars.length;
    final barW = (slotW * 0.48).clamp(12.0, 28.0);

    // Subtle baseline & mid-line
    final guide = Paint()
      ..color = Colors.white10
      ..strokeWidth = 1;
    canvas.drawLine(Offset(0, plotH + 14), Offset(size.width, plotH + 14), guide);
    canvas.drawLine(Offset(0, plotH * 0.5 + 14), Offset(size.width, plotH * 0.5 + 14), guide);

    for (int i = 0; i < bars.length; i++) {
      final (label, val) = bars[i];
      final cx = slotW * i + slotW / 2;
      final h = val <= 0 ? 4.0 : ((val / maxVal) * plotH).clamp(6.0, plotH);
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - barW / 2, plotH + 14 - h, barW, h),
        const Radius.circular(5),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: val > 0
                ? [accent, secondary.withValues(alpha: 0.45)]
                : [Colors.white12, Colors.white10],
          ).createShader(rect.outerRect),
      );

      if (val > 0) {
        final vTp = TextPainter(
          text: TextSpan(
            text: '$val',
            style: SoloText.mono(9, color: accent),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        vTp.paint(canvas, Offset(cx - vTp.width / 2, plotH + 14 - h - 13));
      }

      final lTp = TextPainter(
        text: TextSpan(
          text: label,
          style: SoloText.label(9.5, color: SoloColors.textMuted, letterSpacing: 0.6),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lTp.paint(canvas, Offset(cx - lTp.width / 2, plotH + 19));
    }
  }

  @override
  bool shouldRepaint(covariant _VolumeBarsPainter old) =>
      old.accent != accent || old.bars.length != bars.length;
}

/// Sleek Floating Glassmorphic 5-Tab Tactical Dock (replaces stock NavigationBar).
class FloatingSystemDock extends StatelessWidget {
  const FloatingSystemDock({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    this.hasUpdateBadge = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final bool hasUpdateBadge;

  static const _items = [
    (Icons.accessibility_new_outlined, Icons.accessibility_new_rounded, 'SYSTEM'),
    (Icons.fitness_center_outlined, Icons.fitness_center_rounded, 'TRAIN'),
    (Icons.radar_outlined, Icons.radar_rounded, 'STATUS'),
    (Icons.emoji_events_outlined, Icons.emoji_events_rounded, 'RIVALS'),
    (Icons.tune_outlined, Icons.tune_rounded, 'CONFIG'),
  ];

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, math.max(bottomPad, 10)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: solo.obsidian.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: solo.borderBright.withValues(alpha: 0.45)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.65),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: solo.accent.withValues(alpha: 0.10),
                  blurRadius: 14,
                ),
              ],
            ),
            child: Row(
              children: List.generate(_items.length, (i) {
                final (icon, activeIcon, label) = _items[i];
                final active = i == selectedIndex;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                      onSelect(i);
                    },
                    child: AnimatedContainer(
                      duration: solo.reducedMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 190),
                      curve: Curves.easeOutCubic,
                      decoration: BoxDecoration(
                        color: active ? solo.accent.withValues(alpha: 0.16) : Colors.transparent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: active ? solo.accent.withValues(alpha: 0.55) : Colors.transparent,
                        ),
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (active)
                            Positioned(
                              top: 0,
                              child: Container(
                                width: 22,
                                height: 2.5,
                                decoration: BoxDecoration(
                                  color: solo.accent,
                                  borderRadius: BorderRadius.circular(99),
                                  boxShadow: [
                                    BoxShadow(
                                      color: solo.accent,
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(
                                    active ? activeIcon : icon,
                                    size: 21,
                                    color: active ? solo.accent : SoloColors.textMuted,
                                  ),
                                  if (i == 4 && hasUpdateBadge)
                                    Positioned(
                                      right: -3,
                                      top: -2,
                                      child: Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: SoloColors.emerald,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: solo.obsidian, width: 1.2),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                label,
                                style: SoloText.label(
                                  9.5,
                                  color: active ? Colors.white : SoloColors.textMuted,
                                  letterSpacing: 0.9,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
