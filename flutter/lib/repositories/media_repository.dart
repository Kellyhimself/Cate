import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:tr_cate_ecd_academy/services/api_client.dart';

class MediaRepository {
  MediaRepository({
    required ApiClient apiClient,
    Dio? dio,
  })  : _apiClient = apiClient,
        _dio = dio ?? Dio();

  final ApiClient _apiClient;
  final Dio _dio;
  static const _storageKey = 'cached_video_entries_v1';
  static const _legacyStorageKey = 'cached_video_paths';
  static const int _maxCacheBytes = 150 * 1024 * 1024; // 150 MB

  Future<List<Map<String, dynamic>>> fetchMedia({
    String? ageBracket,
  }) async {
    final response = await _apiClient.getList(
      '/api/v1/media/',
      queryParams: ageBracket != null ? {'age_bracket': ageBracket} : null,
    );
    return response.cast<Map<String, dynamic>>();
  }

  Future<String?> getCachedPath(String mediaId) async {
    final entries = await _loadEntries();
    final index = entries.indexWhere((entry) => entry.mediaId == mediaId);
    if (index == -1) {
      return null;
    }
    final entry = entries[index];
    final file = File(entry.path);
    if (await file.exists()) {
      return file.path;
    }
    entries.removeAt(index);
    await _persistEntries(entries);
    return null;
  }

  Future<String> downloadVideo({
    required String mediaId,
    required String url,
    void Function(int received, int total)? onProgress,
  }) async {
    final directory = await getApplicationSupportDirectory();
    final videosDir = Directory('${directory.path}/videos');
    if (!await videosDir.exists()) {
      await videosDir.create(recursive: true);
    }

    final file = File('${videosDir.path}/$mediaId.mp4');
    await _dio.download(
      url,
      file.path,
      onReceiveProgress: onProgress,
    );

    final fileSize = await file.length();
    await _storeEntry(
      _CachedVideoEntry(
        mediaId: mediaId,
        path: file.path,
        bytes: fileSize,
        savedAt: DateTime.now(),
      ),
    );

    return file.path;
  }

  Future<void> removeCachedVideo(String mediaId) async {
    final entries = await _loadEntries();
    final index = entries.indexWhere((entry) => entry.mediaId == mediaId);
    if (index == -1) {
      return;
    }
    final entry = entries.removeAt(index);
    final file = File(entry.path);
    if (await file.exists()) {
      await file.delete();
    }
    await _persistEntries(entries);
  }

  Future<List<CachedMediaDownload>> listCachedDownloads() async {
    final entries = await _loadEntries();
    entries.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return entries
        .map(
          (entry) => CachedMediaDownload(
            mediaId: entry.mediaId,
            filePath: entry.path,
            bytes: entry.bytes,
            savedAt: entry.savedAt,
          ),
        )
        .toList();
  }

  Future<List<_CachedVideoEntry>> _loadEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_storageKey);
    if (stored != null && stored.isNotEmpty) {
      try {
        final decoded = json.decode(stored) as List<dynamic>;
        final entries = decoded
            .map((item) => _CachedVideoEntry.fromJson(item))
            .whereType<_CachedVideoEntry>()
            .toList();
        return _normalizeEntries(entries);
      } catch (_) {
        await prefs.remove(_storageKey);
        return [];
      }
    }
    final legacy = prefs.getStringList(_legacyStorageKey) ?? [];
    if (legacy.isEmpty) {
      return [];
    }
    final migrated = <_CachedVideoEntry>[];
    for (final record in legacy) {
      final parts = record.split('|');
      if (parts.length != 2) continue;
      final mediaId = parts.first;
      final path = parts.last;
      final file = File(path);
      if (await file.exists()) {
        final size = await file.length();
        migrated.add(
          _CachedVideoEntry(
            mediaId: mediaId,
            path: path,
            bytes: size,
            savedAt: DateTime.now(),
          ),
        );
      }
    }
    await prefs.remove(_legacyStorageKey);
    await _persistEntries(migrated);
    return migrated;
  }

  Future<void> _storeEntry(_CachedVideoEntry newEntry) async {
    final entries = await _loadEntries();
    entries.removeWhere((entry) => entry.mediaId == newEntry.mediaId);
    entries.add(newEntry);
    await _pruneCache(entries);
    await _persistEntries(entries);
  }

  Future<void> _persistEntries(List<_CachedVideoEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    entries.sort((a, b) => a.savedAt.compareTo(b.savedAt));
    final payload =
        json.encode(entries.map((entry) => entry.toJson()).toList());
    await prefs.setString(_storageKey, payload);
  }

  Future<void> _pruneCache(List<_CachedVideoEntry> entries) async {
    entries.sort((a, b) => a.savedAt.compareTo(b.savedAt));
    var totalBytes =
        entries.fold<int>(0, (sum, entry) => sum + entry.bytes);
    while (totalBytes > _maxCacheBytes && entries.isNotEmpty) {
      final oldest = entries.removeAt(0);
      final file = File(oldest.path);
      if (await file.exists()) {
        await file.delete();
      }
      totalBytes -= oldest.bytes;
    }
  }

  Future<List<_CachedVideoEntry>> _normalizeEntries(
    List<_CachedVideoEntry> entries,
  ) async {
    final normalized = <_CachedVideoEntry>[];
    var hasChanges = false;
    for (final entry in entries) {
      final file = File(entry.path);
      if (!await file.exists()) {
        hasChanges = true;
        continue;
      }
      final actualSize = await file.length();
      if (actualSize != entry.bytes) {
        hasChanges = true;
      }
      normalized.add(
        entry.copyWith(bytes: actualSize),
      );
    }
    if (hasChanges) {
      await _persistEntries(normalized);
    }
    return normalized;
  }
}

class CachedMediaDownload {
  const CachedMediaDownload({
    required this.mediaId,
    required this.filePath,
    required this.bytes,
    required this.savedAt,
  });

  final String mediaId;
  final String filePath;
  final int bytes;
  final DateTime savedAt;
}

class _CachedVideoEntry {
  const _CachedVideoEntry({
    required this.mediaId,
    required this.path,
    required this.bytes,
    required this.savedAt,
  });

  final String mediaId;
  final String path;
  final int bytes;
  final DateTime savedAt;

  Map<String, dynamic> toJson() => {
        'media_id': mediaId,
        'path': path,
        'bytes': bytes,
        'saved_at': savedAt.toIso8601String(),
      };

  static _CachedVideoEntry? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final mediaId = json['media_id'] as String?;
    final path = json['path'] as String?;
    final bytes = json['bytes'] as int?;
    final savedAtRaw = json['saved_at'] as String?;
    if (mediaId == null || path == null || bytes == null || savedAtRaw == null) {
      return null;
    }
    final savedAt = DateTime.tryParse(savedAtRaw) ?? DateTime.now();
    return _CachedVideoEntry(
      mediaId: mediaId,
      path: path,
      bytes: bytes,
      savedAt: savedAt,
    );
  }

  _CachedVideoEntry copyWith({
    String? mediaId,
    String? path,
    int? bytes,
    DateTime? savedAt,
  }) {
    return _CachedVideoEntry(
      mediaId: mediaId ?? this.mediaId,
      path: path ?? this.path,
      bytes: bytes ?? this.bytes,
      savedAt: savedAt ?? this.savedAt,
    );
  }
}

