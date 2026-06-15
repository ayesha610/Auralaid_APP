import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/user_profile.dart';

/// Persists the full user profile under app documents (offline, on-device).
class ProfileStorageService {
  ProfileStorageService._();
  static final ProfileStorageService instance = ProfileStorageService._();

  static const _subDir = 'auralaid_profile';
  static const _fileName = 'user_profile.json';

  Future<Directory> _directory() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _subDir));
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<File> _file() async {
    final dir = await _directory();
    return File(p.join(dir.path, _fileName));
  }

  /// Absolute path to the profile JSON (for diagnostics / support).
  Future<String> storagePath() async {
    final f = await _file();
    return f.path;
  }

  Future<UserProfile?> load() async {
    try {
      final file = await _file();
      if (!file.existsSync()) {
        return null;
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        return null;
      }
      final map = json.decode(raw);
      if (map is! Map<String, dynamic>) {
        return null;
      }
      return UserProfile.fromJson(map);
    } catch (e, st) {
      debugPrint('ProfileStorageService.load failed: $e\n$st');
      return null;
    }
  }

  Future<void> save(UserProfile profile) async {
    final file = await _file();
    final withStamp = profile.copyWith(updatedAt: DateTime.now());
    final encoded =
        const JsonEncoder.withIndent('  ').convert(withStamp.toJson());
    await file.writeAsString(encoded, flush: true);
  }

  Future<void> clear() async {
    final file = await _file();
    if (file.existsSync()) {
      await file.delete();
    }
  }
}
