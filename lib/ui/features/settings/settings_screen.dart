import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../domain/models/update_info.dart';
import '../../core/theme.dart';
import '../../core/widgets/solo_hud.dart';
import '../auth/auth_screen.dart';
import '../onboarding/onboarding_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.repo});

  final SoloRepository repo;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TextEditingController _geminiCtrl;

  @override
  void initState() {
    super.initState();
    _geminiCtrl = TextEditingController(text: widget.repo.profile.geminiApiKey);
  }

  @override
  void dispose() {
    _geminiCtrl.dispose();
    super.dispose();
  }

  void _openRestoreDialog() {
    final solo = context.solo;
    final pasteCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: solo.panel,
        title: Text('Restore Metadata Backup', style: SoloText.display(20)),
        content: TextField(
          controller: pasteCtrl,
          maxLines: 6,
          decoration: const InputDecoration(hintText: 'Paste your exported Solo System JSON here...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final ok = await widget.repo.importBackupJson(pasteCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(ok ? 'Backup restored successfully!' : 'Invalid backup JSON.')),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: solo.accent, foregroundColor: SoloColors.voidBg),
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final solo = context.solo;
    final updater = widget.repo.updater;
    final p = widget.repo.profile;
    final currentPreset = widget.repo.themePreset;

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: updater,
        builder: (context, _) {
          final isDownloading = updater.status == UpdateStatus.downloading;
          final isReady = updater.status == UpdateStatus.readyToInstall;
          final hasUpdate = updater.status == UpdateStatus.available;

          return ListView(
            padding: EdgeInsets.fromLTRB(14, 10, 14, MediaQuery.of(context).padding.bottom + 94),
            children: [
              Text('[ SYSTEM CONFIGURATION ]', style: SoloText.label(10.5, color: solo.accent)),
              Text('HUD Theme, Account & Updates', style: SoloText.display(24, height: 1.05)),
              const SizedBox(height: 14),

              // === 4 LIVE SOVEREIGN HUD VISUAL THEMES ===
              SystemWindowCard(
                highlighted: true,
                chamfer: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ MONARCH HUD VISUAL THEME ]', style: SoloText.label(10.5, color: solo.accent)),
                    const SizedBox(height: 2),
                    Text('Live Interface Color Protocol', style: SoloText.display(19)),
                    const SizedBox(height: 10),
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.35,
                      children: SoloThemePreset.values.map((preset) {
                        final t = SoloTokens.forPreset(preset);
                        final active = currentPreset == preset;
                        return GestureDetector(
                          onTap: () {
                            if (solo.hapticsEnabled) HapticFeedback.selectionClick();
                            widget.repo.setThemePreset(preset);
                          },
                          child: AnimatedContainer(
                            duration: solo.reducedMotion ? Duration.zero : const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: active ? t.accent.withValues(alpha: 0.20) : solo.obsidian,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: active ? t.accent : t.accent.withValues(alpha: 0.28),
                                width: active ? 1.6 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(colors: [t.accent, t.secondary]),
                                    boxShadow: [BoxShadow(color: t.accent.withValues(alpha: 0.6), blurRadius: 8)],
                                  ),
                                  child: active
                                      ? const Icon(Icons.check_rounded, size: 15, color: SoloColors.voidBg)
                                      : null,
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        preset.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: SoloText.display(14, color: Colors.white),
                                      ),
                                      Text(
                                        preset.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: SoloText.body(9.5, color: SoloColors.textMuted),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: Colors.white10, height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Stable HUD (Reduced Motion)', style: SoloText.body(13.5, weight: FontWeight.w600)),
                      subtitle: Text(
                        'Freezes scanlines, orbital rings & rapid transitions for battery & eye comfort',
                        style: SoloText.body(11, color: SoloColors.textMuted),
                      ),
                      value: p.reducedMotion,
                      activeThumbColor: solo.accent,
                      onChanged: widget.repo.setReducedMotion,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Tactile Haptic Feedback', style: SoloText.body(13.5, weight: FontWeight.w600)),
                      subtitle: Text(
                        'Crisp physical pulses on set completion, rank ups & timer cues',
                        style: SoloText.body(11, color: SoloColors.textMuted),
                      ),
                      value: p.hapticsEnabled,
                      activeThumbColor: solo.accent,
                      onChanged: widget.repo.setHapticsEnabled,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === REAL FIREBASE ACCOUNT CARD (GOOGLE + EMAIL) ===
              SystemWindowCard(
                accentColor: widget.repo.isSignedIn ? SoloColors.emerald : solo.secondary,
                chamfer: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          widget.repo.isSignedIn ? '[ CLOUD ACCOUNT ACTIVE ]' : '[ OFFLINE LOCAL MODE ]',
                          style: SoloText.label(
                            10.5,
                            color: widget.repo.isSignedIn ? SoloColors.emerald : solo.secondary,
                          ),
                        ),
                        if (p.friendCode.isNotEmpty)
                          GestureDetector(
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: p.friendCode));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Friend Code ${p.friendCode} copied!')),
                              );
                            },
                            child: Text('${p.friendCode} ⧉', style: SoloText.mono(11.5, color: solo.accent)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.repo.isSignedIn
                          ? '${p.displayName} (${p.signedInEmail ?? ""})'
                          : 'Sign in with Google or Email to sync progress across phones, add friends, and join live Challenges.',
                      style: SoloText.body(13, weight: FontWeight.w600),
                    ),
                    const SizedBox(height: 11),
                    SizedBox(
                      width: double.infinity,
                      child: widget.repo.isSignedIn
                          ? TactileSystemButton(
                              label: 'SIGN OUT',
                              compact: true,
                              filled: false,
                              icon: Icons.logout_rounded,
                              accentColor: SoloColors.crimson,
                              onPressed: widget.repo.signOut,
                            )
                          : TactileSystemButton(
                              label: 'SIGN IN WITH GOOGLE OR EMAIL',
                              icon: Icons.login_rounded,
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => AuthScreen(repo: widget.repo, allowSkipOffline: false),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === IN-APP GITHUB AUTO-UPDATER CARD ===
              SystemWindowCard(
                highlighted: hasUpdate || isReady,
                accentColor: isReady ? SoloColors.emerald : solo.accent,
                chamfer: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('[ IN-APP AUTO-UPDATER ]', style: SoloText.label(10.5, color: solo.accent)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: solo.obsidian,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: solo.borderDim),
                          ),
                          child: Text(
                            'v${updater.currentVersion}+${updater.currentBuild}',
                            style: SoloText.mono(11, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      updater.message ??
                          'Checks GitHub Releases (DALI951/solo-system) & downloads APKs in a background foreground service.',
                      style: SoloText.body(12, color: SoloColors.textMuted),
                    ),
                    if (isDownloading) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: updater.progress > 0 ? updater.progress : null,
                          minHeight: 7,
                          color: solo.accent,
                          backgroundColor: Colors.white12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${(updater.progress * 100).round()}%  •  Continues safely if you switch apps',
                        style: SoloText.mono(11, color: solo.accent),
                      ),
                    ],
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: isDownloading
                          ? TactileSystemButton(
                              label: 'STOP / CANCEL DOWNLOAD',
                              icon: Icons.stop_circle_outlined,
                              accentColor: SoloColors.crimson,
                              onPressed: updater.cancelDownload,
                            )
                          : isReady
                              ? TactileSystemButton(
                                  label: 'INSTALL UPDATE NOW',
                                  icon: Icons.install_mobile_rounded,
                                  accentColor: SoloColors.emerald,
                                  onPressed: updater.triggerInstall,
                                )
                              : hasUpdate
                                  ? TactileSystemButton(
                                      label: 'DOWNLOAD ${updater.latestRelease?.tagName ?? "APK"}',
                                      icon: Icons.download_rounded,
                                      loading: updater.isBusy,
                                      onPressed: updater.isBusy ? null : updater.startBackgroundDownload,
                                    )
                                  : TactileSystemButton(
                                      label: updater.status == UpdateStatus.checking
                                          ? 'CHECKING...'
                                          : 'CHECK FOR UPDATES',
                                      icon: Icons.refresh_rounded,
                                      filled: false,
                                      loading: updater.status == UpdateStatus.checking,
                                      onPressed: updater.isBusy ? null : () => updater.checkForUpdates(),
                                    ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === 3D ANATOMY STYLE & PROGRAM SETTINGS ===
              SystemWindowCard(
                chamfer: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ 3D ANATOMY & PROGRAM ]', style: SoloText.label(10.5, color: solo.accent)),
                    const SizedBox(height: 6),
                    Text(
                      '${p.heightCm}cm • ${p.weightKg.toStringAsFixed(0)}kg (BMI ${p.bmi.toStringAsFixed(1)}) • ${p.primaryGoal}',
                      style: SoloText.mono(12, color: Colors.white),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: const Text('Suit X-Ray'),
                          selected: p.avatarAppearance == 'suit',
                          selectedColor: solo.accent,
                          labelStyle: SoloText.body(
                            12,
                            color: p.avatarAppearance == 'suit' ? SoloColors.voidBg : SoloColors.textMain,
                            weight: FontWeight.w700,
                          ),
                          onSelected: (_) => widget.repo.setAvatarAppearance('suit'),
                        ),
                        ChoiceChip(
                          label: const Text('Full Cinema Anatomy'),
                          selected: p.avatarAppearance == 'anatomy',
                          selectedColor: solo.secondary,
                          labelStyle: SoloText.body(
                            12,
                            color: p.avatarAppearance == 'anatomy' ? Colors.white : SoloColors.textMain,
                            weight: FontWeight.w700,
                          ),
                          onSelected: (_) => widget.repo.setAvatarAppearance('anatomy'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 11),
                    SizedBox(
                      width: double.infinity,
                      child: TactileSystemButton(
                        label: 'EDIT BIOMETRICS, MAXES & PROGRAM',
                        compact: true,
                        filled: false,
                        icon: Icons.tune_rounded,
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => OnboardingScreen(repo: widget.repo, isEditMode: true),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === OPTIONAL GEMINI AI COACH KEY ===
              SystemWindowCard(
                chamfer: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ OPTIONAL AI COACH KEY ]', style: SoloText.label(10.5, color: solo.accent)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _geminiCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Gemini API Key (Live AI Coach Tips)',
                        hintText: 'Optional — built-in offline AI engine works without it',
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: TactileSystemButton(
                        label: 'SAVE KEY',
                        compact: true,
                        filled: false,
                        onPressed: () async {
                          await widget.repo.updateProfile(
                            p.copyWith(geminiApiKey: _geminiCtrl.text.trim()),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('AI Coach key saved securely.')),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === METADATA BACKUP & RESTORE ===
              SystemWindowCard(
                accentColor: SoloColors.emerald,
                chamfer: 14,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('[ DATA PRESERVATION & BACKUP ]', style: SoloText.label(10.5, color: SoloColors.emerald)),
                    const SizedBox(height: 6),
                    Text(
                      'All profile, XP, history, skill mastery, PRs, streaks, and challenges are synced to your account and mirrored locally across updates.',
                      style: SoloText.body(12, color: SoloColors.textMuted),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TactileSystemButton(
                            label: 'EXPORT JSON',
                            compact: true,
                            filled: false,
                            icon: Icons.copy_rounded,
                            accentColor: SoloColors.emerald,
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: widget.repo.exportBackupJson()));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Full JSON backup copied to clipboard!')),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TactileSystemButton(
                            label: 'RESTORE',
                            compact: true,
                            filled: false,
                            icon: Icons.restore_rounded,
                            onPressed: _openRestoreDialog,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
