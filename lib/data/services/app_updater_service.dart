import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../../domain/models/update_info.dart';

/// Manages checking GitHub Releases and orchestrating background-safe APK downloads
/// via the native Android Foreground Service (`UpdateDownloadService`).
/// Enforces an in-process lock (`_busyLock`) + native AtomicBoolean lock to guarantee
/// repeated clicks can never start overlapping checks, downloads, or multiple installers.
class AppUpdaterService extends ChangeNotifier {
  static const String githubOwner = 'DALI951';
  static const String githubRepo = 'solo-system';

  static const MethodChannel _method = MethodChannel('com.dali.solosystem/updater');
  static const EventChannel _events = EventChannel('com.dali.solosystem/updater_events');

  StreamSubscription<dynamic>? _sub;

  String currentVersion = '1.0.0';
  String currentBuild = '1';
  UpdateStatus status = UpdateStatus.idle;
  GitHubReleaseInfo? latestRelease;
  double progress = 0.0;
  int downloadedBytes = 0;
  int totalBytes = 0;
  String? apkPath;
  String? message;

  bool _checkLock = false;
  bool _installLock = false;

  bool get isBusy =>
      _checkLock ||
      status == UpdateStatus.checking ||
      status == UpdateStatus.downloading;

  bool get canCancel => status == UpdateStatus.downloading;

  Future<void> init() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final vMap = await _method.invokeMethod<Map<dynamic, dynamic>>('getAppVersion');
        if (vMap != null) {
          currentVersion = vMap['version']?.toString() ?? currentVersion;
          currentBuild = vMap['build']?.toString() ?? currentBuild;
        }
        await _method.invokeMethod('requestNotificationPermission');
        final initial = await _method.invokeMethod<Map<dynamic, dynamic>>('getUpdateState');
        if (initial != null) _applyNativeSnapshot(initial);
        _sub = _events.receiveBroadcastStream().listen((event) {
          if (event is Map<dynamic, dynamic>) {
            _applyNativeSnapshot(event);
          }
        });
      } catch (_) {}
    }
    notifyListeners();
  }

  void _applyNativeSnapshot(Map<dynamic, dynamic> snap) {
    final s = snap['state']?.toString() ?? 'idle';
    progress = (snap['progress'] as num?)?.toDouble() ?? 0.0;
    downloadedBytes = (snap['downloadedBytes'] as num?)?.toInt() ?? 0;
    totalBytes = (snap['totalBytes'] as num?)?.toInt() ?? 0;
    apkPath = snap['apkPath']?.toString();
    final err = snap['error']?.toString();

    switch (s) {
      case 'downloading':
        status = UpdateStatus.downloading;
        message = 'Downloading in background... ${(progress * 100).round()}%';
        break;
      case 'readyToInstall':
        status = UpdateStatus.readyToInstall;
        message = 'Update downloaded. Ready to install.';
        break;
      case 'cancelled':
        status = UpdateStatus.cancelled;
        message = 'Update download cancelled. Temporary files cleaned up.';
        break;
      case 'error':
        status = UpdateStatus.error;
        message = err ?? 'Update download failed.';
        break;
      default:
        break;
    }
    notifyListeners();
  }

  Future<void> checkForUpdates({bool silent = false}) async {
    if (_checkLock || status == UpdateStatus.downloading) return;
    _checkLock = true;
    if (!silent) {
      status = UpdateStatus.checking;
      message = 'Checking GitHub Releases...';
      notifyListeners();
    }

    try {
      final uri = Uri.parse(
        'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest',
      );
      final resp = await http.get(
        uri,
        headers: const {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'SoloSystem-Flutter-App',
        },
      ).timeout(const Duration(seconds: 15));

      if (resp.statusCode == 404) {
        status = UpdateStatus.upToDate;
        message = 'You are on the latest version (v$currentVersion).';
        notifyListeners();
        return;
      }

      if (resp.statusCode != 200) {
        throw Exception('GitHub API HTTP ${resp.statusCode}');
      }

      final jsonMap = jsonDecode(resp.body) as Map<String, dynamic>;
      final tagName = (jsonMap['tag_name'] as String? ?? '').trim();
      final cleanVer = tagName.replaceFirst(RegExp(r'^[vV]'), '');
      final assets = (jsonMap['assets'] as List<dynamic>? ?? []);
      Map<String, dynamic>? apkAsset;
      for (final a in assets) {
        final m = a as Map<String, dynamic>;
        final name = (m['name'] as String? ?? '').toLowerCase();
        if (name.endsWith('.apk')) {
          apkAsset = m;
          break;
        }
      }

      if (apkAsset == null) {
        status = UpdateStatus.upToDate;
        message = 'Release $tagName has no APK asset yet.';
        notifyListeners();
        return;
      }

      final release = GitHubReleaseInfo(
        tagName: tagName,
        version: cleanVer,
        releaseNotes: (jsonMap['body'] as String? ?? 'Performance & feature improvements.').trim(),
        apkUrl: apkAsset['browser_download_url'] as String,
        apkName: apkAsset['name'] as String,
        apkSizeBytes: (apkAsset['size'] as num?)?.toInt() ?? 0,
        publishedAt: (jsonMap['published_at'] as String? ?? ''),
      );
      latestRelease = release;

      if (_isNewerVersion(release.version, currentVersion)) {
        status = UpdateStatus.available;
        message = 'Version ${release.tagName} is available!';
      } else {
        status = UpdateStatus.upToDate;
        message = 'Up to date (v$currentVersion).';
      }
    } catch (e) {
      if (!silent) {
        status = UpdateStatus.error;
        message = 'Update check failed: $e';
      }
    } finally {
      _checkLock = false;
      notifyListeners();
    }
  }

  Future<void> startBackgroundDownload() async {
    final rel = latestRelease;
    if (rel == null || status == UpdateStatus.downloading) return;
    status = UpdateStatus.downloading;
    progress = 0.0;
    message = 'Starting background foreground service...';
    notifyListeners();

    try {
      await _method.invokeMethod('startUpdateDownload', {
        'url': rel.apkUrl,
        'version': rel.tagName,
      });
    } catch (e) {
      status = UpdateStatus.error;
      message = 'Failed to start updater service: $e';
      notifyListeners();
    }
  }

  Future<void> cancelDownload() async {
    if (!canCancel) return;
    try {
      await _method.invokeMethod('cancelUpdateDownload');
    } catch (_) {}
  }

  Future<String?> triggerInstall() async {
    if (_installLock || apkPath == null) return null;
    _installLock = true;
    try {
      final res = await _method.invokeMethod<String>('installApk', {'path': apkPath});
      if (res == 'PERMISSION_REQUIRED') {
        message = 'Allow "Install unknown apps" for Solo System, then tap Install again.';
        notifyListeners();
      }
      return res;
    } catch (e) {
      message = 'Could not launch installer: $e';
      notifyListeners();
      return null;
    } finally {
      Future.delayed(const Duration(seconds: 2), () => _installLock = false);
    }
  }

  Future<void> postSystemNotification({required String title, required String body}) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _method.invokeMethod('showNotification', {'title': title, 'body': body});
    } catch (_) {}
  }

  static bool _isNewerVersion(String remote, String local) {
    final rParts = remote.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final lParts = local.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = rParts.length > lParts.length ? rParts.length : lParts.length;
    for (var i = 0; i < len; i++) {
      final rv = i < rParts.length ? rParts[i] : 0;
      final lv = i < lParts.length ? lParts[i] : 0;
      if (rv > lv) return true;
      if (rv < lv) return false;
    }
    return false;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
