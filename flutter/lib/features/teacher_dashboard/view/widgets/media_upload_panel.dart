import 'dart:async';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../service/teacher_media_upload_service.dart';

class MediaUploadPanel extends StatefulWidget {
  const MediaUploadPanel({super.key});

  @override
  State<MediaUploadPanel> createState() => _MediaUploadPanelState();
}

class _MediaUploadPanelState extends State<MediaUploadPanel> {
  late TeacherMediaUploadService _uploadService;
  bool _didInit = false;
  bool _isPicking = false;
  final List<_UploadTracker> _uploads = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInit) {
      _uploadService = context.read<TeacherMediaUploadService>();
      _didInit = true;
    }
  }

  @override
  void dispose() {
    for (final upload in _uploads) {
      upload.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSelectFiles() async {
    try {
      setState(() {
        _isPicking = true;
      });
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['mp4', 'mov', 'mkv', 'webm'],
        allowMultiple: true,
        withData: kIsWeb,
      );

      if (result == null || result.files.isEmpty) {
        return;
      }

      for (final file in result.files) {
        _startUpload(file);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isPicking = false;
        });
      }
    }
  }

  void _startUpload(PlatformFile file) {
    final tracker = _UploadTracker(file: file);
    setState(() {
      _uploads.insert(0, tracker);
    });

    try {
      final task = _uploadService.uploadLessonVideo(file: file);
      tracker
        ..task = task
        ..status = _UploadStatus.uploading;

      tracker.subscription = task.snapshotEvents.listen(
        (snapshot) {
          if (!mounted) return;
          final progress = snapshot.totalBytes == 0
              ? 0.0
              : snapshot.bytesTransferred / snapshot.totalBytes;
          setState(() {
            tracker.progress = progress.isFinite ? progress : 0.0;
            tracker.status = _statusFromTaskState(snapshot.state, tracker.status);
          });
        },
        onError: (error, stackTrace) {
          if (!mounted) return;
          setState(() {
            tracker.status = _UploadStatus.failed;
            tracker.errorMessage = error.toString();
          });
        },
      );

      task.whenComplete(() async {
        final snapshot = task.snapshot;
        if (snapshot.state == TaskState.success) {
          final downloadUrl =
              await _uploadService.getDownloadUrl(snapshot.ref);

          tracker.storageRef = snapshot.ref;

          if (!mounted) return;
          setState(() {
            tracker.status = _UploadStatus.processing;
            tracker.progress = 1.0;
            tracker.downloadUrl = downloadUrl;
            tracker.metadataStatus = MetadataSyncStatus.pristine;
            tracker.metadataError = null;
          });

          try {
            final thumbnailUrl = await _uploadService.generateAndUploadThumbnail(
              file: file,
              videoRef: snapshot.ref,
            );
            if (!mounted) return;
            setState(() {
              tracker.thumbnailUrl = thumbnailUrl;
              tracker.status = _UploadStatus.completed;
            });
          } catch (error) {
            if (!mounted) return;
            setState(() {
              tracker.thumbnailError = error.toString();
              tracker.status = _UploadStatus.completed;
            });
          }
        } else if (snapshot.state == TaskState.canceled) {
          if (!mounted) return;
          setState(() {
            tracker.status = _UploadStatus.cancelled;
          });
        }
      });
    } on Exception catch (error) {
      setState(() {
        tracker.status = _UploadStatus.failed;
        tracker.errorMessage = error.toString();
      });
    }
  }

  Future<void> _cancelUpload(_UploadTracker tracker) async {
    await tracker.task?.cancel();
    setState(() {
      tracker.status = _UploadStatus.cancelled;
      tracker.progress = 0.0;
    });
  }

  void _showYoutubeDialog() {
    showDialog<void>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: const Text('Attach YouTube lesson'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(
              labelText: 'YouTube URL',
              hintText: 'https://youtube.com/watch?v=...',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('YouTube linking is coming soon.'),
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  void _handleMetadataChange(
    _UploadTracker tracker,
    _UploadMetadata metadata,
  ) {
    final hasChanged = !tracker.metadata.equals(metadata);
    if (!hasChanged) return;

    setState(() {
      tracker.metadata = metadata;
      if (tracker.metadataStatus != MetadataSyncStatus.syncing) {
        tracker.metadataStatus = MetadataSyncStatus.dirty;
      }
      tracker.metadataError = null;
    });
  }

  Future<void> _saveMetadata(_UploadTracker tracker) async {
    if (tracker.storageRef == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Storage reference unavailable. Upload might still be processing.'),
        ),
      );
      return;
    }

    setState(() {
      tracker.metadataStatus = MetadataSyncStatus.syncing;
      tracker.metadataError = null;
    });

    try {
      final customMetadata = _buildCustomMetadata(tracker);
      await _uploadService.applyCustomMetadata(
        ref: tracker.storageRef!,
        metadata: customMetadata,
      );

      if (!mounted) return;
      setState(() {
        tracker.metadataStatus = MetadataSyncStatus.synced;
        tracker.metadataError = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lesson metadata synced to storage.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        tracker.metadataStatus = MetadataSyncStatus.error;
        tracker.metadataError = error.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not sync metadata: $error'),
        ),
      );
    }
  }

  Map<String, String> _buildCustomMetadata(_UploadTracker tracker) {
    final metadata = tracker.metadata;
    final tags = metadata.tags
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();
    final data = <String, String>{
      'title': metadata.title,
      'description': metadata.description,
      'age_range': metadata.ageRange ?? '',
      'tags': tags.join(','),
      'thumbnail_url': tracker.thumbnailUrl ?? '',
      'download_url': tracker.downloadUrl ?? '',
      'original_file_name': tracker.fileName,
      'storage_object': tracker.storageRef?.fullPath ?? '',
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    return data;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 720;
        final dropzone = _UploadDropzone(
          isSelecting: _isPicking,
          onSelectFiles: _handleSelectFiles,
          onAttachLink: _showYoutubeDialog,
        );
        final checklist = _UploadChecklist(theme: Theme.of(context));
        final queue = _UploadQueue(
          uploads: _uploads,
          onCancel: _cancelUpload,
          onMetadataChanged: _handleMetadataChange,
          onSaveMetadata: _saveMetadata,
        );

        if (isWide) {
          return Flex(
            crossAxisAlignment: CrossAxisAlignment.start,
            direction: Axis.horizontal,
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  children: [
                    dropzone,
                    const SizedBox(height: 24),
                    Expanded(child: queue),
                  ],
                ),
              ),
              const SizedBox(width: 24),
              Expanded(
                flex: 2,
                child: checklist,
              ),
            ],
          );
        }

        final queueHeight = constraints.hasBoundedHeight
            ? ((constraints.maxHeight * 0.6).clamp(240.0, 480.0)).toDouble()
            : 360.0;

        return ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            dropzone,
            const SizedBox(height: 24),
            checklist,
            const SizedBox(height: 24),
            SizedBox(
              height: queueHeight,
              child: queue,
            ),
          ],
        );
      },
    );
  }
}

class _UploadDropzone extends StatelessWidget {
  const _UploadDropzone({
    required this.isSelecting,
    required this.onSelectFiles,
    required this.onAttachLink,
  });

  final bool isSelecting;
  final VoidCallback onSelectFiles;
  final VoidCallback onAttachLink;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: 240),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.4),
          width: 1.5,
        ),
        color: theme.colorScheme.primary.withOpacity(0.08),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.video_collection_outlined,
            size: 48,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Drop lesson videos here',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'MP4 • MOV • MKV • WEBM — up to 500 MB per lesson recommended',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              ElevatedButton.icon(
                onPressed: isSelecting ? null : onSelectFiles,
                icon: const Icon(Icons.upload_file),
                label: Text(isSelecting ? 'Preparing...' : 'Select files'),
              ),
              OutlinedButton.icon(
                onPressed: onAttachLink,
                icon: const Icon(Icons.link),
                label: const Text('Attach YouTube URL'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Uploads stream directly to Firebase Storage. Progress will appear in the queue below.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurface.withOpacity(0.6),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _UploadChecklist extends StatelessWidget {
  const _UploadChecklist({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final checklistItems = [
      'Generate quick captions or upload your transcript.',
      'Tag lessons with skill focus and age bracket.',
      'Set visibility windows and publish date.',
      'Preview thumbnail before going live.',
    ];

    return Container(
      constraints: const BoxConstraints(minHeight: 220),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: theme.colorScheme.surfaceVariant.withOpacity(0.35),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Upload checklist',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          for (final item in checklistItems)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check_circle_outline, size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.playlist_add_check),
            label: const Text('Plan metadata fields'),
          ),
        ],
      ),
    );
  }
}

class _UploadQueue extends StatelessWidget {
  const _UploadQueue({
    required this.uploads,
    required this.onCancel,
    required this.onMetadataChanged,
    required this.onSaveMetadata,
  });

  final List<_UploadTracker> uploads;
  final Future<void> Function(_UploadTracker tracker) onCancel;
  final void Function(_UploadTracker tracker, _UploadMetadata metadata)
      onMetadataChanged;
  final Future<void> Function(_UploadTracker tracker) onSaveMetadata;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (uploads.isEmpty) {
      return Container(
        width: double.infinity,
        decoration: BoxDecoration(
          border: Border.all(
            color: theme.colorScheme.onSurface.withOpacity(0.08),
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Text(
          'Upload queue empty. Select lesson files to get started.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withOpacity(0.6),
          ),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Upload queue',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Material(
              elevation: 1,
              child: ListView.separated(
                itemCount: uploads.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final upload = uploads[index];
                  return _UploadQueueTile(
                    upload: upload,
                    onCancel: onCancel,
                    onMetadataChanged: onMetadataChanged,
                    onSaveMetadata: onSaveMetadata,
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UploadQueueTile extends StatelessWidget {
  const _UploadQueueTile({
    required this.upload,
    required this.onCancel,
    required this.onMetadataChanged,
    required this.onSaveMetadata,
  });

  final _UploadTracker upload;
  final Future<void> Function(_UploadTracker tracker) onCancel;
  final void Function(_UploadTracker tracker, _UploadMetadata metadata)
      onMetadataChanged;
  final Future<void> Function(_UploadTracker tracker) onSaveMetadata;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = upload.status;
    final statusColor = _statusColor(theme, status);
    final statusLabel = _statusLabel(status);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      upload.fileName,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatBytes(upload.fileSize),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text(
                  statusLabel,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: status == _UploadStatus.uploading
                ? upload.progress
                : 1.0,
            backgroundColor: theme.colorScheme.surfaceVariant.withOpacity(0.6),
          ),
          if (status == _UploadStatus.processing) ...[
            const SizedBox(height: 8),
            Text(
              'Processing upload… generating thumbnail.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
          ],
          if (upload.errorMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              upload.errorMessage!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          if (upload.thumbnailError != null) ...[
            const SizedBox(height: 8),
            Text(
              upload.thumbnailError!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          if (upload.downloadUrl != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              upload.downloadUrl!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ],
          if (upload.thumbnailUrl != null) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                upload.thumbnailUrl!,
                height: 120,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Text(
                  'Thumbnail preview unavailable.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _MetadataEditor(
            metadata: upload.metadata,
            enabled: status == _UploadStatus.completed,
            onChanged: (meta) => onMetadataChanged(upload, meta),
          ),
          const SizedBox(height: 8),
          _MetadataStatusRow(
            upload: upload,
            onSaveMetadata: onSaveMetadata,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (status == _UploadStatus.uploading)
                TextButton.icon(
                  onPressed: () => onCancel(upload),
                  icon: const Icon(Icons.stop),
                  label: const Text('Cancel upload'),
                ),
              if (status == _UploadStatus.completed && upload.downloadUrl != null)
                TextButton.icon(
                  onPressed: () => _copyLink(context, upload.downloadUrl!),
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Copy link'),
                ),
              if (status == _UploadStatus.completed &&
                  upload.downloadUrl != null &&
                  upload.thumbnailUrl != null)
                const SizedBox(width: 12),
              if (status == _UploadStatus.completed && upload.thumbnailUrl != null)
                TextButton.icon(
                  onPressed: () => _copyLink(context, upload.thumbnailUrl!),
                  icon: const Icon(Icons.image_outlined),
                  label: const Text('Copy thumbnail URL'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Color _statusColor(ThemeData theme, _UploadStatus status) {
    switch (status) {
      case _UploadStatus.pending:
      case _UploadStatus.uploading:
        return theme.colorScheme.primary;
      case _UploadStatus.processing:
        return theme.colorScheme.tertiary;
      case _UploadStatus.completed:
        return theme.colorScheme.secondary;
      case _UploadStatus.failed:
        return theme.colorScheme.error;
      case _UploadStatus.cancelled:
        return theme.colorScheme.onSurface.withOpacity(0.6);
    }
  }

  String _statusLabel(_UploadStatus status) {
    switch (status) {
      case _UploadStatus.pending:
        return 'Pending';
      case _UploadStatus.uploading:
        return 'Uploading';
      case _UploadStatus.processing:
        return 'Processing';
      case _UploadStatus.completed:
        return 'Completed';
      case _UploadStatus.failed:
        return 'Failed';
      case _UploadStatus.cancelled:
        return 'Cancelled';
    }
  }

  Future<void> _copyLink(BuildContext context, String link) async {
    await Clipboard.setData(ClipboardData(text: link));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Download link copied to clipboard.'),
      ),
    );
  }
}

class _UploadTracker {
  _UploadTracker({required this.file})
      : id = '${DateTime.now().microsecondsSinceEpoch}-${file.name}',
        fileName = file.name,
        fileSize = file.size,
        metadata = _UploadMetadata.initial();

  final String id;
  final PlatformFile file;
  final String fileName;
  final int? fileSize;
  UploadTask? task;
  StreamSubscription<TaskSnapshot>? subscription;
  double progress = 0;
  _UploadStatus status = _UploadStatus.pending;
  String? downloadUrl;
  String? errorMessage;
  String? thumbnailUrl;
  String? thumbnailError;
  _UploadMetadata metadata;
  Reference? storageRef;
  MetadataSyncStatus metadataStatus = MetadataSyncStatus.pristine;
  String? metadataError;

  void dispose() {
    subscription?.cancel();
  }
}

enum _UploadStatus {
  pending,
  uploading,
  processing,
  completed,
  failed,
  cancelled,
}

enum MetadataSyncStatus {
  pristine,
  dirty,
  syncing,
  synced,
  error,
}

_UploadStatus _statusFromTaskState(TaskState state, _UploadStatus current) {
  switch (state) {
    case TaskState.running:
      return _UploadStatus.uploading;
    case TaskState.success:
      return _UploadStatus.processing;
    case TaskState.canceled:
      return _UploadStatus.cancelled;
    case TaskState.error:
      return _UploadStatus.failed;
    case TaskState.paused:
      return current;
  }
}

String _formatBytes(int? bytes) {
  if (bytes == null || bytes <= 0) {
    return 'Unknown size';
  }
  const units = ['B', 'KB', 'MB', 'GB'];
  var value = bytes.toDouble();
  var unitIndex = 0;
  while (value >= 1024 && unitIndex < units.length - 1) {
    value /= 1024;
    unitIndex++;
  }
  return '${value.toStringAsFixed(value < 10 && unitIndex > 0 ? 1 : 0)} ${units[unitIndex]}';
}

class _UploadMetadata {
  const _UploadMetadata({
    required this.title,
    required this.description,
    required this.tags,
    this.ageRange,
  });

  factory _UploadMetadata.initial() => const _UploadMetadata(
        title: '',
        description: '',
        tags: <String>[],
      );

  final String title;
  final String description;
  final List<String> tags;
  final String? ageRange;

  _UploadMetadata copyWith({
    String? title,
    String? description,
    List<String>? tags,
    String? ageRange,
  }) {
    return _UploadMetadata(
      title: title ?? this.title,
      description: description ?? this.description,
      tags: tags ?? this.tags,
      ageRange: ageRange ?? this.ageRange,
    );
  }

  bool equals(_UploadMetadata other) {
    if (identical(this, other)) return true;
    if (title != other.title ||
        description != other.description ||
        ageRange != other.ageRange ||
        tags.length != other.tags.length) {
      return false;
    }
    for (var i = 0; i < tags.length; i++) {
      if (tags[i] != other.tags[i]) {
        return false;
      }
    }
    return true;
  }
}

class _MetadataEditor extends StatefulWidget {
  const _MetadataEditor({
    required this.metadata,
    required this.enabled,
    required this.onChanged,
  });

  final _UploadMetadata metadata;
  final bool enabled;
  final ValueChanged<_UploadMetadata> onChanged;

  @override
  State<_MetadataEditor> createState() => _MetadataEditorState();
}

class _MetadataEditorState extends State<_MetadataEditor> {
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _tagController;
  late List<String> _tags;
  String? _ageRange;

  static const _ageRanges = [
    null,
    '2-3 years',
    '4 years',
    '5-6 years',
    '7+ years',
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.metadata.title);
    _descriptionController =
        TextEditingController(text: widget.metadata.description);
    _tagController = TextEditingController();
    _tags = List<String>.from(widget.metadata.tags);
    _ageRange = widget.metadata.ageRange;

    _titleController.addListener(_notifyChange);
    _descriptionController.addListener(_notifyChange);
  }

  @override
  void didUpdateWidget(covariant _MetadataEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.metadata.title != _titleController.text) {
      _titleController
        ..removeListener(_notifyChange)
        ..text = widget.metadata.title
        ..addListener(_notifyChange);
    }
    if (widget.metadata.description != _descriptionController.text) {
      _descriptionController
        ..removeListener(_notifyChange)
        ..text = widget.metadata.description
        ..addListener(_notifyChange);
    }
    if (!_listEquals(widget.metadata.tags, _tags)) {
      setState(() {
        _tags = List<String>.from(widget.metadata.tags);
      });
    }
    if (widget.metadata.ageRange != _ageRange) {
      setState(() {
        _ageRange = widget.metadata.ageRange;
      });
    }
  }

  @override
  void dispose() {
    _titleController
      ..removeListener(_notifyChange)
      ..dispose();
    _descriptionController
      ..removeListener(_notifyChange)
      ..dispose();
    _tagController.dispose();
    super.dispose();
  }

  void _notifyChange() {
    widget.onChanged(
      _UploadMetadata(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        tags: _tags,
        ageRange: _ageRange,
      ),
    );
  }

  void _addTag() {
    final raw = _tagController.text.trim();
    if (raw.isEmpty) return;
    if (_tags.contains(raw)) {
      _tagController.clear();
      return;
    }
    setState(() {
      _tags = [..._tags, raw];
    });
    _tagController.clear();
    _notifyChange();
  }

  void _removeTag(String tag) {
    setState(() {
      _tags = _tags.where((t) => t != tag).toList();
    });
    _notifyChange();
  }

  void _onAgeRangeChanged(String? value) {
    setState(() {
      _ageRange = value;
    });
    _notifyChange();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _titleController,
          enabled: widget.enabled,
          decoration: const InputDecoration(
            labelText: 'Lesson title',
            hintText: 'e.g. Shapes and Colors Warm-Up',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _descriptionController,
          enabled: widget.enabled,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Short description',
            hintText: 'What should teachers/parents know about this lesson?',
          ),
        ),
        const SizedBox(height: 12),
        InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Age range',
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String?>(
              value: _ageRange,
              isExpanded: true,
              hint: const Text('Select age bracket (optional)'),
              onChanged: widget.enabled ? _onAgeRangeChanged : null,
              items: _ageRanges
                  .map(
                    (value) => DropdownMenuItem<String?>(
                      value: value,
                      child: Text(value ?? 'All ages'),
                    ),
                  )
                  .toList(),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _tagController,
          enabled: widget.enabled,
          decoration: InputDecoration(
            labelText: 'Tags',
            hintText: 'Add skill focus, curriculum topics, etc.',
            suffixIcon: IconButton(
              icon: const Icon(Icons.add),
              onPressed: widget.enabled ? _addTag : null,
              tooltip: 'Add tag',
            ),
          ),
          onSubmitted: (_) => _addTag(),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _tags.isEmpty
              ? [
                  Text(
                    'No tags yet. Add keywords to help parents discover content.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.6),
                    ),
                  ),
                ]
              : _tags
                  .map(
                    (tag) => Chip(
                      label: Text(tag),
                      onDeleted: widget.enabled ? () => _removeTag(tag) : null,
                    ),
                  )
                  .toList(),
        ),
        const SizedBox(height: 8),
        _MetadataSummary(metadata: widget.metadata),
      ],
    );
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

class _MetadataSummary extends StatelessWidget {
  const _MetadataSummary({required this.metadata});

  final _UploadMetadata metadata;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasInfo = metadata.title.isNotEmpty ||
        metadata.description.isNotEmpty ||
        metadata.tags.isNotEmpty ||
        metadata.ageRange != null;

    if (!hasInfo) {
      return Text(
        'Complete the details above to prep this lesson for publishing.',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurface.withOpacity(0.6),
        ),
      );
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.25),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (metadata.title.isNotEmpty)
            Text(
              metadata.title,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          if (metadata.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              metadata.description,
              style: theme.textTheme.bodySmall,
            ),
          ],
          if (metadata.ageRange != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.cake_outlined, size: 16),
                const SizedBox(width: 6),
                Text(
                  metadata.ageRange!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
          if (metadata.tags.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: metadata.tags
                  .map(
                    (tag) => Chip(
                      label: Text(tag),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _MetadataStatusRow extends StatelessWidget {
  const _MetadataStatusRow({
    required this.upload,
    required this.onSaveMetadata,
  });

  final _UploadTracker upload;
  final Future<void> Function(_UploadTracker tracker) onSaveMetadata;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = _label(upload.metadataStatus);
    final color = _color(theme, upload.metadataStatus);
    final actionLabel = _actionLabel(upload.metadataStatus);
    final icon = _icon(upload.metadataStatus);
    final enabled = _isActionEnabled(upload);
    final hasError = upload.metadataStatus == MetadataSyncStatus.error &&
        (upload.metadataError ?? '').isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: enabled ? () => onSaveMetadata(upload) : null,
              icon: icon,
              label: Text(actionLabel),
            ),
          ],
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Text(
            upload.metadataError!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }

  static bool _isActionEnabled(_UploadTracker upload) {
    if (upload.status != _UploadStatus.completed) {
      return false;
    }
    if (upload.storageRef == null) {
      return false;
    }
    if (upload.metadataStatus == MetadataSyncStatus.syncing ||
        upload.metadataStatus == MetadataSyncStatus.synced) {
      return false;
    }
    return true;
  }

  static String _label(MetadataSyncStatus status) {
    switch (status) {
      case MetadataSyncStatus.pristine:
        return 'Not synced';
      case MetadataSyncStatus.dirty:
        return 'Draft changes';
      case MetadataSyncStatus.syncing:
        return 'Syncing';
      case MetadataSyncStatus.synced:
        return 'Synced';
      case MetadataSyncStatus.error:
        return 'Sync failed';
    }
  }

  static String _actionLabel(MetadataSyncStatus status) {
    switch (status) {
      case MetadataSyncStatus.syncing:
        return 'Syncing…';
      case MetadataSyncStatus.synced:
        return 'Synced';
      case MetadataSyncStatus.error:
        return 'Retry sync';
      case MetadataSyncStatus.pristine:
      case MetadataSyncStatus.dirty:
        return 'Save metadata';
    }
  }

  static Widget _icon(MetadataSyncStatus status) {
    switch (status) {
      case MetadataSyncStatus.syncing:
        return const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        );
      case MetadataSyncStatus.synced:
        return const Icon(Icons.verified_outlined);
      case MetadataSyncStatus.error:
        return const Icon(Icons.refresh_outlined);
      case MetadataSyncStatus.pristine:
      case MetadataSyncStatus.dirty:
        return const Icon(Icons.cloud_upload_outlined);
    }
  }

  static Color _color(ThemeData theme, MetadataSyncStatus status) {
    switch (status) {
      case MetadataSyncStatus.pristine:
        return theme.colorScheme.onSurface.withOpacity(0.6);
      case MetadataSyncStatus.dirty:
        return theme.colorScheme.primary;
      case MetadataSyncStatus.syncing:
        return theme.colorScheme.tertiary;
      case MetadataSyncStatus.synced:
        return theme.colorScheme.secondary;
      case MetadataSyncStatus.error:
        return theme.colorScheme.error;
    }
  }
}
