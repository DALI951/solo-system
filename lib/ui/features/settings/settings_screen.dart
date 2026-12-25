import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../data/repositories/solo_repository.dart';
import '../../../domain/models/update_info.dart';
import '../../core/theme.dart';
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
  late TextEditingController _tripoCtrl;

  @override
  void initState() {
    super.initState();
    _geminiCtrl = TextEditingController(text: widget.repo.profile.geminiApiKey);
    _tripoCtrl = TextEditingController(text: widget.repo.profile.tripoApiKey);
  }

  @override
  void dispose() {
    _geminiCtrl.dispose();
    _tripoCtrl.dispose();
    super.dispose();
  }

  void _openRestoreDialog() {
    final pasteCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SoloColors.panel,
        title: const Text('Restore Metadata Backup'),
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
            child: const Text('Restore'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final updater = widget.repo.updater;
    final p = widget.repo.profile;

    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: updater,
        builder: (context, _) {
          final isDownloading = updater.status == UpdateStatus.downloading;
          final isReady = updater.status == UpdateStatus.readyToInstall;
          final hasUpdate = updater.status == UpdateStatus.available;
          final hasPhoto = widget.repo.frontPhotoDataUrl != null || widget.repo.backPhotoDataUrl != null;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              const Text('SYSTEM CONTROL & ACCOUNT', style: TextStyle(color: SoloColors.cyan, fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              const SizedBox(height: 2),
              const Text('Profile & Updates', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),

              // === REAL FIREBASE ACCOUNT CARD ===
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: widget.repo.isSignedIn ? SoloColors.emerald.withValues(alpha: 0.5) : SoloColors.violet),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          widget.repo.isSignedIn ? 'CLOUD ACCOUNT ACTIVE' : 'OFFLINE LOCAL MODE',
                          style: TextStyle(
                            color: widget.repo.isSignedIn ? SoloColors.emerald : SoloColors.violet,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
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
                            child: Text(
                              '${p.friendCode} ⧉',
                              style: const TextStyle(color: SoloColors.cyan, fontSize: 11.5, fontWeight: FontWeight.w800),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.repo.isSignedIn
                          ? '${p.displayName} (${p.signedInEmail ?? ""})'
                          : 'Sign up or sign in to sync progress across phones, add friends, and join live Challenges.',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: widget.repo.isSignedIn
                          ? OutlinedButton.icon(
                              onPressed: widget.repo.signOut,
                              icon: const Icon(Icons.logout_rounded, size: 17),
                              label: const Text('SIGN OUT'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFFECDD3),
                                side: const BorderSide(color: SoloColors.crimson),
                              ),
                            )
                          : ElevatedButton.icon(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => AuthScreen(repo: widget.repo, allowSkipOffline: false),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.login_rounded, size: 18),
                              label: const Text('SIGN UP / SIGN IN'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SoloColors.cyan,
                                foregroundColor: SoloColors.voidBg,
                                textStyle: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === IN-APP GITHUB AUTO-UPDATER CARD ===
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: hasUpdate || isReady ? SoloColors.cyan : SoloColors.borderDim),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('IN-APP AUTO-UPDATER', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: SoloColors.obsidian,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: SoloColors.borderDim),
                          ),
                          child: Text('v${updater.currentVersion}+${updater.currentBuild}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      updater.message ?? 'Checks GitHub Releases (DALI951/solo-system) & downloads APKs in a background foreground service.',
                      style: const TextStyle(color: SoloColors.textMuted, fontSize: 12),
                    ),
                    if (isDownloading) ...[
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: LinearProgressIndicator(
                          value: updater.progress > 0 ? updater.progress : null,
                          minHeight: 7,
                          color: SoloColors.cyan,
                          backgroundColor: Colors.white12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${(updater.progress * 100).round()}%  •  Continues safely if you switch apps',
                        style: const TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w600),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (isDownloading)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: updater.cancelDownload,
                              icon: const Icon(Icons.stop_circle_outlined),
                              label: const Text('STOP / CANCEL'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SoloColors.crimson.withValues(alpha: 0.22),
                                foregroundColor: const Color(0xFFFECDD3),
                                side: const BorderSide(color: SoloColors.crimson),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          )
                        else if (isReady)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: updater.triggerInstall,
                              icon: const Icon(Icons.install_mobile_rounded),
                              label: const Text('INSTALL UPDATE NOW'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SoloColors.emerald,
                                foregroundColor: SoloColors.voidBg,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                textStyle: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          )
                        else if (hasUpdate)
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: updater.isBusy ? null : updater.startBackgroundDownload,
                              icon: const Icon(Icons.download_rounded),
                              label: Text('DOWNLOAD ${updater.latestRelease?.tagName ?? "APK"}'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: SoloColors.cyan,
                                foregroundColor: SoloColors.voidBg,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                textStyle: const TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          )
                        else
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: updater.isBusy ? null : () => updater.checkForUpdates(),
                              icon: updater.status == UpdateStatus.checking
                                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: SoloColors.cyan))
                                  : const Icon(Icons.refresh_rounded),
                              label: Text(updater.status == UpdateStatus.checking ? 'CHECKING...' : 'CHECK FOR UPDATES'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: SoloColors.cyan,
                                side: const BorderSide(color: SoloColors.borderBright),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === 3D BODY APPEARANCE & 4-SIDE RE-SCAN ===
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: SoloColors.borderDim),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('3D BODY MODEL & 4-SIDE SCAN', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                    const SizedBox(height: 6),
                    Text(
                      '${p.heightCm}cm • ${p.weightKg.toStringAsFixed(0)}kg (BMI ${p.bmi.toStringAsFixed(1)}) • ${p.primaryGoal}',
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 7,
                      children: [
                        ChoiceChip(
                          label: const Text('With Shirt'),
                          selected: p.avatarAppearance == 'clothed',
                          selectedColor: SoloColors.cyan,
                          labelStyle: TextStyle(color: p.avatarAppearance == 'clothed' ? SoloColors.voidBg : SoloColors.textMain, fontWeight: FontWeight.w700),
                          onSelected: (_) => widget.repo.setAvatarAppearance('clothed'),
                        ),
                        ChoiceChip(
                          label: const Text('Shirtless'),
                          selected: p.avatarAppearance == 'shirtless',
                          selectedColor: SoloColors.violet,
                          labelStyle: TextStyle(color: p.avatarAppearance == 'shirtless' ? Colors.white : SoloColors.textMain, fontWeight: FontWeight.w700),
                          onSelected: (_) => widget.repo.setAvatarAppearance('shirtless'),
                        ),
                        if (hasPhoto)
                          ChoiceChip(
                            label: const Text('My Photo 3D'),
                            selected: p.avatarAppearance == 'photo',
                            selectedColor: SoloColors.emerald,
                            labelStyle: TextStyle(color: p.avatarAppearance == 'photo' ? SoloColors.voidBg : SoloColors.textMain, fontWeight: FontWeight.w700),
                            onSelected: (_) => widget.repo.setAvatarAppearance('photo'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => OnboardingScreen(repo: widget.repo, isRescanMode: true),
                            ),
                          );
                        },
                        icon: const Icon(Icons.accessibility_new_rounded),
                        label: const Text('EDIT INTAKE OR RE-SCAN 4 SIDES'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === OPTIONAL AI KEYS (GEMINI + TRIPO3D) ===
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: SoloColors.borderDim),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('OPTIONAL CLOUD AI KEYS', style: TextStyle(color: SoloColors.cyan, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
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
                    TextField(
                      controller: _tripoCtrl,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Tripo3D API Key (Optional Cloud Photo-to-3D)',
                        hintText: 'Optional — on-device 4-photo 3D projection works free',
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          await widget.repo.updateProfile(
                            p.copyWith(
                              geminiApiKey: _geminiCtrl.text.trim(),
                              tripoApiKey: _tripoCtrl.text.trim(),
                            ),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('AI keys saved securely.')),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: SoloColors.panelElevated,
                          foregroundColor: SoloColors.cyan,
                          side: const BorderSide(color: SoloColors.borderDim),
                        ),
                        child: const Text('SAVE KEYS'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // === METADATA BACKUP & RESTORE ===
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: SoloColors.panel,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: SoloColors.borderDim),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('DATA PRESERVATION & BACKUP', style: TextStyle(color: SoloColors.emerald, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                    const SizedBox(height: 6),
                    const Text(
                      'All profile, PRs, streaks, and challenges are synced to your account and mirrored locally across updates.',
                      style: TextStyle(color: SoloColors.textMuted, fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: widget.repo.exportBackupJson()));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Full JSON backup copied to clipboard!')),
                              );
                            },
                            icon: const Icon(Icons.copy_rounded, size: 17),
                            label: const Text('EXPORT JSON'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _openRestoreDialog,
                            icon: const Icon(Icons.restore_rounded, size: 17),
                            label: const Text('RESTORE'),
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
