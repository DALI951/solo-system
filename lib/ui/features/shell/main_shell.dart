import 'package:flutter/material.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../domain/models/update_info.dart';
import '../../core/theme.dart';
import '../auth/auth_screen.dart';
import '../challenges/challenges_screen.dart';
import '../home/home_screen.dart';
import '../onboarding/onboarding_screen.dart';
import '../settings/settings_screen.dart';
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

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([widget.repo, widget.repo.updater]),
      builder: (context, _) {
        if (!widget.repo.isInitialized) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: SoloColors.cyan),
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

        return Scaffold(
          body: Stack(
            children: [
              IndexedStack(
                index: _tabIndex,
                children: [
                  HomeScreen(
                    repo: widget.repo,
                    onStartWorkout: ({String? focusDemo}) {
                      setState(() {
                        _workoutDemoKey = focusDemo;
                        _tabIndex = 1;
                      });
                    },
                    onOpenChallenges: () => setState(() => _tabIndex = 2),
                  ),
                  WorkoutScreen(
                    repo: widget.repo,
                    initialDemoKey: _workoutDemoKey,
                  ),
                  ChallengesScreen(repo: widget.repo),
                  SettingsScreen(repo: widget.repo),
                ],
              ),

              // Live PR / AI Breakthrough Toast Banner
              if (widget.repo.activeToastTitle != null)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  left: 14,
                  right: 14,
                  child: Material(
                    color: Colors.transparent,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: SoloColors.obsidian.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(
                          color: widget.repo.activeToastViolet ? SoloColors.violet : SoloColors.cyan,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: (widget.repo.activeToastViolet ? SoloColors.violet : SoloColors.cyan)
                                .withValues(alpha: 0.28),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Icon(
                            widget.repo.activeToastViolet ? Icons.bolt_rounded : Icons.auto_awesome,
                            color: widget.repo.activeToastViolet ? SoloColors.violet : SoloColors.cyan,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.repo.activeToastTitle!,
                                  style: TextStyle(
                                    color: widget.repo.activeToastViolet ? SoloColors.violet : SoloColors.cyan,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                Text(
                                  widget.repo.activeToastBody ?? '',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // Compact Update Available Pill if newer GitHub Release exists
              if (showUpdatePill && _tabIndex != 3 && widget.repo.activeToastTitle == null)
                Positioned(
                  top: MediaQuery.of(context).padding.top + 6,
                  right: 16,
                  child: GestureDetector(
                    onTap: () => setState(() => _tabIndex = 3),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: SoloColors.cyan.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: SoloColors.cyan),
                      ),
                      child: Text(
                        updater.status == UpdateStatus.downloading
                            ? '↓ ${(updater.progress * 100).round()}%'
                            : (updater.status == UpdateStatus.readyToInstall
                                ? '✓ INSTALL UPDATE'
                                : '↑ UPDATE AVAILABLE'),
                        style: const TextStyle(
                          color: SoloColors.cyan,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: SoloColors.obsidian,
            indicatorColor: SoloColors.cyan.withValues(alpha: 0.18),
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.accessibility_new_outlined),
                selectedIcon: Icon(Icons.accessibility_new_rounded, color: SoloColors.cyan),
                label: 'System',
              ),
              NavigationDestination(
                icon: Icon(Icons.fitness_center_outlined),
                selectedIcon: Icon(Icons.fitness_center_rounded, color: SoloColors.cyan),
                label: 'Train',
              ),
              NavigationDestination(
                icon: Icon(Icons.emoji_events_outlined),
                selectedIcon: Icon(Icons.emoji_events_rounded, color: SoloColors.cyan),
                label: 'Rivals',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune_outlined),
                selectedIcon: Icon(Icons.tune_rounded, color: SoloColors.cyan),
                label: 'Settings',
              ),
            ],
          ),
        );
      },
    );
  }
}
