import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme.dart';
import 'solo_hud.dart';

/// Represents an earned milestone that triggers a full-screen Solo Leveling
/// holographic celebration sequence (`LEVEL UP`, `RANK PROMOTION`, `PR BROKEN`, `QUEST CLEARED`).
class SystemCelebrationEvent {
  const SystemCelebrationEvent({
    required this.badgeTag,
    required this.headline,
    required this.subtitle,
    required this.rankLetter,
    required this.accentColor,
    this.statHighlights = const [],
  });

  final String badgeTag;
  final String headline;
  final String subtitle;
  final String rankLetter;
  final Color accentColor;
  final List<(String, String)> statHighlights;
}

/// Full-screen holographic breakthrough sequence (instant tap-to-dismiss, reduced-motion safe).
class SystemCelebrationOverlay extends StatefulWidget {
  const SystemCelebrationOverlay({
    super.key,
    required this.event,
    required this.onDismiss,
  });

  final SystemCelebrationEvent event;
  final VoidCallback onDismiss;

  @override
  State<SystemCelebrationOverlay> createState() => _SystemCelebrationOverlayState();
}

class _SystemCelebrationOverlayState extends State<SystemCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _scale = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutBack);
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic);
    _ctrl.forward();
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final ev = widget.event;
    final accent = ev.accentColor;

    return GestureDetector(
      onTap: widget.onDismiss,
      child: Material(
        color: Colors.transparent,
        child: FadeTransition(
          opacity: solo.reducedMotion ? const AlwaysStoppedAnimation(1.0) : _fade,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
            child: Container(
              color: Colors.black.withValues(alpha: 0.78),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ScaleTransition(
                scale: solo.reducedMotion ? const AlwaysStoppedAnimation(1.0) : _scale,
                child: SystemWindowCard(
                  accentColor: accent,
                  highlighted: true,
                  chamfer: 18,
                  padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Expanding holographic horizon line
                      Container(
                        height: 2,
                        width: 140,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Colors.transparent, accent, Colors.transparent],
                          ),
                          boxShadow: [BoxShadow(color: accent, blurRadius: 12)],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: accent.withValues(alpha: 0.7)),
                        ),
                        child: Text(
                          '[ ${ev.badgeTag} ]',
                          style: SoloText.label(11, color: accent, letterSpacing: 2.0),
                        ),
                      ),
                      const SizedBox(height: 18),
                      HexRankCrest(
                        rankLetter: ev.rankLetter,
                        color: accent,
                        size: 78,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        ev.headline,
                        textAlign: TextAlign.center,
                        style: SoloText.display(
                          30,
                          color: Colors.white,
                          letterSpacing: 2.2,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ev.subtitle,
                        textAlign: TextAlign.center,
                        style: SoloText.body(13.5, color: SoloColors.textMuted),
                      ),
                      if (ev.statHighlights.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: ev.statHighlights
                              .map(
                                (pair) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: solo.obsidian,
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(color: accent.withValues(alpha: 0.45)),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        pair.$1,
                                        style: SoloText.label(9.5, color: SoloColors.textMuted),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        pair.$2,
                                        style: SoloText.mono(14, color: accent),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: TactileSystemButton(
                          label: 'ACKNOWLEDGE',
                          accentColor: accent,
                          onPressed: widget.onDismiss,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Holographic floating top `[ SYSTEM NOTIFICATION ]` banner.
class SystemToastBanner extends StatelessWidget {
  const SystemToastBanner({
    super.key,
    required this.title,
    required this.body,
    required this.isSecondary,
    this.onDismiss,
  });

  final String title;
  final String body;
  final bool isSecondary;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final accent = isSecondary ? solo.secondary : solo.accent;

    return GestureDetector(
      onTap: onDismiss,
      child: Material(
        color: Colors.transparent,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: -18.0, end: 0.0),
          duration: solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          builder: (_, dy, child) => Transform.translate(
            offset: Offset(0, dy),
            child: child,
          ),
          child: SystemWindowCard(
            accentColor: accent,
            highlighted: true,
            chamfer: 11,
            fillAlpha: 0.96,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: accent.withValues(alpha: 0.7)),
                  ),
                  child: Icon(
                    isSecondary ? Icons.bolt_rounded : Icons.auto_awesome_rounded,
                    color: accent,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '[ $title ]',
                        style: SoloText.label(10.5, color: accent, letterSpacing: 1.4),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SoloText.body(12.5, color: SoloColors.textMain, weight: FontWeight.w600),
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
