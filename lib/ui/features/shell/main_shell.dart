import 'package:flutter/material.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../domain/models/update_info.dart';
import '../../core/theme.dart';
import '../../core/widgets/solo_hud.dart';
import '../../core/widgets/system_overlays.dart';
import '../auth/auth_screen.dart';
import '../challenges/challenges_screen.dart';
import '../home/home_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/settings_screen.dart';
import '../status/status_screen.dart';
import '../workout/workout_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.repo});

  final SoloRepository repo;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tabIndex = 0;
  String? _workoutDemoKey;
  int _workoutModeRequest = 0; // 0 = quest, 1 = dungeon, 2 = codex
  int _workoutRequestNonce = 0;

  void _openWorkout({String? focusDemo, int mode = 0}) {
    setState(() {
      _workoutDemoKey = focusDemo;
      _workoutModeRequest = mode;
      _workoutRequestNonce += 1;
      _tabIndex = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.repo, widget.repo.updater]),
      builder: (context, _) {
        final solo = context.solo;

        if (!widget.repo.isInitialized) {
          return Scaffold(
            body: HolographicBackdrop(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HexRankCrest(rankLetter: 'SL', color: solo.accent, size: 72),
                    const SizedBox(height: 16),
                    Text(
                      'SYNCHRONIZING SYSTEM...',
                      style: SoloText.label(12, color: solo.accent, letterSpacing: 2.2),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (widget.repo.needsAuthGate) {
          return AuthScreen(repo: widget.repo);
        }

        if (!widget.repo.profile.onboardingComplete) {
          return OnboardingScreen(repo: widget.repo);
        }

        if (widget.repo.requestedTabIndex != null) {
          final targetTab = widget.repo.requestedTabIndex!;
          widget.repo.consumeRequestedTab();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _tabIndex != targetTab) {
              setState(() => _tabIndex = targetTab);
            }
          });
        }

        final updater = widget.repo.updater;
        final showUpdatePill = updater.status == UpdateStatus.available ||
            updater.status == UpdateStatus.downloading ||
            updater.status == UpdateStatus.readyToInstall;

        final showFloatingRest = widget.repo.isRestActive && _tabIndex != 1;

        return Scaffold(
          extendBody: true,
          body: HolographicBackdrop(
            showScanline: _tabIndex != 0, // Keep 3D WebGL stage distraction-free
            child: Stack(
              children: [
                IndexedStack(
                  index: _tabIndex,
                  children: [
                    HomeScreen(
                      repo: widget.repo,
                      onStartWorkout: ({String? focusDemo}) =>
                          _openWorkout(focusDemo: focusDemo, mode: 0),
                      onOpenDungeons: () => _openWorkout(mode: 1),
                      onOpenStatus: () => setState(() => _tabIndex = 2),
                      onOpenChallenges: () => setState(() => _tabIndex = 3),
                    ),
                    WorkoutScreen(
                      repo: widget.repo,
                      initialDemoKey: _workoutDemoKey,
                      requestedMode: _workoutModeRequest,
                      requestNonce: _workoutRequestNonce,
                    ),
                    StatusScreen(
                      repo: widget.repo,
                      onInspect3dMovement: (demoKey) =>
                          _openWorkout(focusDemo: demoKey, mode: 2),
                      onOpenDungeons: () => _openWorkout(mode: 1),
                    ),
                    ChallengesScreen(repo: widget.repo),
                    SettingsScreen(repo: widget.repo),
                  ],
                ),

                // Live Holographic System Toast Banner
                if (widget.repo.activeToastTitle != null)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 8,
                    left: 14,
                    right: 14,
                    child: SystemToastBanner(
                      title: widget.repo.activeToastTitle!,
                      body: widget.repo.activeToastBody ?? '',
                      isSecondary: widget.repo.activeToastViolet,
                      onDismiss: widget.repo.dismissToast,
                    ),
                  ),

                // Compact Update Pill if newer GitHub Release exists
                if (showUpdatePill && _tabIndex != 4 && widget.repo.activeToastTitle == null)
                  Positioned(
                    top: MediaQuery.of(context).padding.top + 8,
                    right: 16,
                    child: GestureDetector(
                      onTap: () => setState(() => _tabIndex = 4),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: solo.obsidian.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: solo.accent),
                          boxShadow: [
                            BoxShadow(color: solo.accent.withValues(alpha: 0.28), blurRadius: 12),
                          ],
                        ),
                        child: Text(
                          updater.status == UpdateStatus.downloading
                              ? '↓ ${(updater.progress * 100).round()}%'
                              : (updater.status == UpdateStatus.readyToInstall
                                  ? '✓ INSTALL UPDATE'
                                  : '↑ UPDATE AVAILABLE'),
                          style: SoloText.mono(10, color: solo.accent),
                        ),
                      ),
                    ),
                  ),

                // Persistent Cross-Tab Floating Rest Timer Bar
                if (showFloatingRest)
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: MediaQuery.of(context).padding.bottom + 82,
                    child: _FloatingRestBar(
                      repo: widget.repo,
                      onJumpToTrain: () => setState(() => _tabIndex = 1),
                    ),
                  ),

                // Full-Screen Cinematic Breakthrough Overlay (Level Up / Rank Up / PR / Quest / Dungeon)
                if (widget.repo.pendingCelebration != null)
                  Positioned.fill(
                    child: SystemCelebrationOverlay(
                      event: widget.repo.pendingCelebration!,
                      onDismiss: widget.repo.dismissCelebration,
                    ),
                  ),
              ],
            ),
          ),
          bottomNavigationBar: FloatingSystemDock(
            selectedIndex: _tabIndex,
            hasUpdateBadge: showUpdatePill,
            onSelect: (i) => setState(() => _tabIndex = i),
          ),
        );
      },
    );
  }
}

class _FloatingRestBar extends StatelessWidget {
  const _FloatingRestBar({
    required this.repo,
    required this.onJumpToTrain,
  });

  final SoloRepository repo;
  final VoidCallback onJumpToTrain;

  @override
  Widget build(BuildContext context) {
    final rem = repo.restRemainingSec;
    final mins = (rem ~/ 60).toString();
    final secs = (rem % 60).toString().padLeft(2, '0');

    return GestureDetector(
      onTap: onJumpToTrain,
      child: SystemWindowCard(
        accentColor: SoloColors.amber,
        highlighted: true,
        chamfer: 10,
        fillAlpha: 0.96,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        child: Row(
          children: [
            const Icon(Icons.timer_rounded, color: SoloColors.amber, size: 18),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'REST TIMER • ${repo.restLabel}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SoloText.label(9.5, color: SoloColors.amber),
                  ),
                  Text(
                    '$mins:$secs remaining',
                    style: SoloText.mono(13.5, color: Colors.white),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => repo.adjustGlobalRestTimer(15),
              style: TextButton.styleFrom(
                foregroundColor: SoloColors.amber,
                minimumSize: const Size(42, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text('+15s', style: SoloText.mono(11, color: SoloColors.amber)),
            ),
            TextButton(
              onPressed: repo.cancelGlobalRestTimer,
              style: TextButton.styleFrom(
                foregroundColor: SoloColors.textMuted,
                minimumSize: const Size(42, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text('SKIP', style: SoloText.label(10.5, color: SoloColors.textMuted)),
            ),
          ],
        ),
      ),
    );
  }
}
