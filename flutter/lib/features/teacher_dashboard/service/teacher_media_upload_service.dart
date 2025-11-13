import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:video_thumbnail/video_thumbnail.dart';

import 'package:tr_cate_ecd_academy/services/api_client.dart';

class UploadCancelledException implements Exception {
  @override
  String toString() => 'UploadCancelledException';
}

class UploadFailedException implements Exception {
  UploadFailedException(this.message);

  final String message;

  @override
  String toString() => 'UploadFailedException: $message';
}

enum UploadPhase { preparing, uploading, completed, failed, cancelled }

class UploadProgress {
  UploadProgress({
    required this.bytesSent,
    required this.totalBytes,
    required this.phase,
  });

  final int bytesSent;
  final int totalBytes;
  final UploadPhase phase;

  double get fraction =>
      totalBytes == 0 ? 0 : (bytesSent / totalBytes).clamp(0.0, 1.0);
}

class CloudflareUploadResult {
  CloudflareUploadResult({
    required this.objectKey,
    required this.publicUrl,
    required this.contentType,
  });

  final String objectKey;
  final String publicUrl;
  final String contentType;
}

class SignedUploadDetails {
  SignedUploadDetails({
    required this.uploadUrl,
    required this.objectKey,
    required this.publicUrl,
    required this.expiresIn,
  });

  final Uri uploadUrl;
  final String objectKey;
  final String publicUrl;
  final Duration expiresIn;
}

class CloudflareUploadHandle {
  CloudflareUploadHandle._(
    this._progressController,
    this._resultCompleter,
    this._cancelCallback,
  );

  final StreamController<UploadProgress> _progressController;
  final Completer<CloudflareUploadResult> _resultCompleter;
  final VoidCallback _cancelCallback;

  Stream<UploadProgress> get progressStream => _progressController.stream;
  Future<CloudflareUploadResult> get result => _resultCompleter.future;

  Future<void> cancel() async {
    _cancelCallback();
    try {
      await _resultCompleter.future;
    } catch (_) {
      // ignore cancellation errors
    }
  }
}

class TeacherMediaUploadService {
  TeacherMediaUploadService({
    required this.apiClient,
    http.Client? httpClient,
  }) : _httpClient = httpClient ?? http.Client();

  final ApiClient apiClient;
  final http.Client _httpClient;

  Future<CloudflareUploadHandle> uploadLessonVideo({
    required PlatformFile file,
  }) async {
    final contentType = _resolveContentType(file.extension);
    final signedUpload = await _requestSignedUpload(
      filename: file.name,
      contentType: contentType,
      prefix: 'lessons/uploads',
    );
    return _startUpload(
      file: file,
      signedUpload: signedUpload,
      contentType: contentType,
    );
  }

  Future<String?> generateAndUploadThumbnail({
    required PlatformFile file,
    required String videoObjectKey,
    int maxWidth = 512,
  }) async {
    if (kIsWeb || file.path == null) {
      return null;
    }

    try {
      final thumbnailData = await VideoThumbnail.thumbnailData(
        video: file.path!,
        imageFormat: ImageFormat.PNG,
        maxWidth: maxWidth,
        quality: 75,
      );

      if (thumbnailData == null) {
        throw Exception('Unable to generate thumbnail for ${file.name}.');
      }

      final thumbnailName = _buildThumbnailName(videoObjectKey);
      final signedUpload = await _requestSignedUpload(
        filename: thumbnailName,
        contentType: 'image/png',
        prefix: 'lessons/thumbnails',
      );
      await _uploadBytes(
        bytes: thumbnailData,
        signedUpload: signedUpload,
        contentType: 'image/png',
      );
      return signedUpload.publicUrl;
    } on MissingPluginException catch (_) {
      return null;
    } on UnsupportedError catch (_) {
      return null;
    }
  }

  Future<void> dispose() async {
    _httpClient.close();
  }

  Future<SignedUploadDetails> _requestSignedUpload({
    required String filename,
    required String contentType,
    required String prefix,
  }) async {
    final response = await apiClient.post(
      '/api/v1/media/uploads/sign',
      body: {
        'filename': filename,
        'content_type': contentType,
        'prefix': prefix,
      },
    );

    final uploadUrl = Uri.parse(response['upload_url'] as String);
    final publicUrl = response['public_url'] as String;
    final objectKey = response['object_key'] as String;
    final expiresIn = Duration(seconds: (response['expires_in'] as int?) ?? 900);

    if (kDebugMode) {
      debugPrint(
        '[TeacherMediaUploadService] Signed upload for $filename -> $objectKey',
      );
    }

    return SignedUploadDetails(
      uploadUrl: uploadUrl,
      objectKey: objectKey,
      publicUrl: publicUrl,
      expiresIn: expiresIn,
    );
  }

  CloudflareUploadHandle _startUpload({
    required PlatformFile file,
    required SignedUploadDetails signedUpload,
    required String contentType,
  }) {
    final progressController = StreamController<UploadProgress>();
    final resultCompleter = Completer<CloudflareUploadResult>();
    var cancelled = false;
    var totalBytes = 0;

    Future<void>.microtask(() async {
      try {
        totalBytes = await _computeTotalBytes(file);
        _safeAddProgress(
          progressController,
          UploadProgress(
            bytesSent: 0,
            totalBytes: totalBytes,
            phase: UploadPhase.preparing,
          ),
        );

        await _uploadWithProgress(
          file: file,
          signedUpload: signedUpload,
          contentType: contentType,
          totalBytes: totalBytes,
          isCancelled: () => cancelled,
          onProgress: (sent) {
            _safeAddProgress(
              progressController,
              UploadProgress(
                bytesSent: sent,
                totalBytes: totalBytes,
                phase: UploadPhase.uploading,
              ),
            );
          },
        );

        if (cancelled) {
          throw UploadCancelledException();
        }

        final result = CloudflareUploadResult(
          objectKey: signedUpload.objectKey,
          publicUrl: signedUpload.publicUrl,
          contentType: contentType,
        );
        if (!resultCompleter.isCompleted) {
          resultCompleter.complete(result);
        }
        _safeAddProgress(
          progressController,
          UploadProgress(
            bytesSent: totalBytes,
            totalBytes: totalBytes,
            phase: UploadPhase.completed,
          ),
        );
      } on UploadCancelledException catch (error) {
        if (!resultCompleter.isCompleted) {
          resultCompleter.completeError(error);
        }
        _safeAddProgress(
          progressController,
          UploadProgress(
            bytesSent: 0,
            totalBytes: totalBytes,
            phase: UploadPhase.cancelled,
          ),
        );
      } catch (error, stackTrace) {
        if (!resultCompleter.isCompleted) {
          resultCompleter.completeError(error, stackTrace);
        }
        if (kDebugMode) {
          debugPrint(
            '[TeacherMediaUploadService] Upload failed for ${file.name}: $error',
          );
        }
        _safeAddProgress(
          progressController,
          UploadProgress(
            bytesSent: 0,
            totalBytes: totalBytes,
            phase: UploadPhase.failed,
          ),
        );
      } finally {
        await progressController.close();
      }
    });

    void cancel() {
      cancelled = true;
    }

    return CloudflareUploadHandle._(
      progressController,
      resultCompleter,
      cancel,
    );
  }

  Future<void> _uploadWithProgress({
    required PlatformFile file,
    required SignedUploadDetails signedUpload,
    required String contentType,
    required int totalBytes,
    required bool Function() isCancelled,
    required void Function(int bytesSent) onProgress,
  }) async {
    final request = http.StreamedRequest('PUT', signedUpload.uploadUrl)
      ..headers['Content-Type'] = contentType;

    final stream = _openFileStream(file);
    var sent = 0;

    await for (final chunk in stream) {
      if (isCancelled()) {
        throw UploadCancelledException();
      }
      request.sink.add(chunk);
      sent += chunk.length;
      onProgress(sent);
    }

    await request.sink.close();
    final response = await _httpClient.send(request);

    if (response.statusCode >= 400) {
      final body = await response.stream.bytesToString();
      throw UploadFailedException(
        'Upload failed with status ${response.statusCode}: $body',
      );
    }

    await response.stream.drain();
  }

  Future<void> _uploadBytes({
    required Uint8List bytes,
    required SignedUploadDetails signedUpload,
    required String contentType,
  }) async {
    final request = http.StreamedRequest('PUT', signedUpload.uploadUrl)
      ..headers['Content-Type'] = contentType
      ..contentLength = bytes.length;
    request.sink.add(bytes);
    await request.sink.close();

    final response = await _httpClient.send(request);
    if (response.statusCode >= 400) {
      final body = await response.stream.bytesToString();
      throw UploadFailedException(
        'Thumbnail upload failed with status ${response.statusCode}: $body',
      );
    }
    await response.stream.drain();
  }

  Stream<List<int>> _openFileStream(PlatformFile file) {
    if (file.path != null) {
      return File(file.path!).openRead();
    }

    final data = file.bytes;
    if (data != null) {
      return Stream<List<int>>.fromIterable([data]);
    }

    throw ArgumentError('No file data available for ${file.name}.');
  }

  Future<int> _computeTotalBytes(PlatformFile file) async {
    if (file.size > 0) {
      return file.size;
    }
    if (file.bytes != null) {
      return file.bytes!.length;
    }
    if (file.path != null) {
      return File(file.path!).length();
    }
    return 0;
  }

  String _resolveContentType(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'mp4':
        return 'video/mp4';
      case 'mov':
        return 'video/quicktime';
      case 'mkv':
        return 'video/x-matroska';
      case 'webm':
        return 'video/webm';
      default:
        return 'application/octet-stream';
    }
  }

  String _buildThumbnailName(String videoObjectKey) {
    final base = videoObjectKey.split('/').last.split('.').first;
    return '$base-thumbnail.png';
  }

  void _safeAddProgress(
    StreamController<UploadProgress> controller,
    UploadProgress progress,
  ) {
    if (!controller.isClosed) {
      controller.add(progress);
    }
  }
}
