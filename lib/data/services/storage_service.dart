import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';

/// Persists all user data safely across APK updates using atomic temp-file writes
/// plus an automatic mirrored backup copy under `backups/solo_system_backup.json`.
class StorageService {
  static const String _primaryFile = 'solo_system_state_v1.json';
  static const String _backupSubdir = 'backups';
  static const String _backupFile = 'solo_system_backup.json';

  Future<File> _getPrimary() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_primaryFile');
  }

  Future<File> _getMirrorBackup() async {
    final dir = await getApplicationDocumentsDirectory();
    final bDir = Directory('${dir.path}${Platform.pathSeparator}$_backupSubdir');
    if (!await bDir.exists()) {
      await bDir.create(recursive: true);
    }
    return File('${bDir.path}${Platform.pathSeparator}$_backupFile');
  }

  Future<Map<String, dynamic>?> loadState() async {
    try {
      final primary = await _getPrimary();
      if (await primary.exists()) {
        final raw = await primary.readAsString();
        return jsonDecode(raw) as Map<String, dynamic>;
      }
      // Fallback automatically to mirror backup if primary was missing
      final backup = await _getMirrorBackup();
      if (await backup.exists()) {
        final raw = await backup.readAsString();
        return jsonDecode(raw) as Map<String, dynamic>;
      }
    } catch (_) {
      try {
        final backup = await _getMirrorBackup();
        if (await backup.exists()) {
          final raw = await backup.readAsString();
          return jsonDecode(raw) as Map<String, dynamic>;
        }
      } catch (_) {}
    }
    return null;
  }

  Future<void> saveState(Map<String, dynamic> data) async {
    final payload = const JsonEncoder.withIndent('  ').convert(data);
    final primary = await _getPrimary();
    final tmp = File('${primary.path}.tmp');
    await tmp.writeAsString(payload, flush: true);
    if (await primary.exists()) {
      await primary.delete();
    }
    await tmp.rename(primary.path);

    // Keep automatic mirror copy for safety across updates
    try {
      final mirror = await _getMirrorBackup();
      await mirror.writeAsString(payload, flush: true);
    } catch (_) {}
  }

  Future<String> getBackupPath() async {
    final f = await _getMirrorBackup();
    return f.path;
  }
}
