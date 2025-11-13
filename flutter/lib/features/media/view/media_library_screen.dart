import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import 'package:tr_cate_ecd_academy/features/child_lock/child_lock_service.dart';
import 'package:tr_cate_ecd_academy/features/child_lock/widgets/child_lock_dialogs.dart';
import 'package:tr_cate_ecd_academy/features/child_lock/widgets/child_mode_guard.dart';
import 'package:tr_cate_ecd_academy/features/media/service/media_feedback_service.dart';
import 'package:tr_cate_ecd_academy/features/media/widgets/post_class_feedback_sheet.dart';
import 'package:tr_cate_ecd_academy/features/teacher_dashboard/view/teacher_dashboard_screen.dart';
import 'package:tr_cate_ecd_academy/repositories/media_repository.dart';

class MediaLibraryScreen extends StatefulWidget {
  const MediaLibraryScreen({
    super.key,
    required this.planId,
    required this.ageBracket,
  });

  final String planId;
  final String ageBracket;

  @override
  State<MediaLibraryScreen> createState() => _MediaLibraryScreenState();
}

class _MediaLibraryScreenState extends State<MediaLibraryScreen> {
  late MediaRepository _mediaRepository;
  late Future<List<Map<String, dynamic>>> _mediaFuture;
  late ChildLockService _childLockService;
  late MediaFeedbackService _feedbackService;
  Map<String, dynamic>? _nowPlayingItem;
  VoidCallback? _videoStatusListener;
  final Set<String> _feedbackPromptedMediaIds = {};
  final Set<String> _feedbackSubmittedMediaIds = {};
  bool _isFeedbackPromptVisible = false;
  List<Map<String, dynamic>> _mediaCatalog = [];

  final Map<String, double> _downloadProgress = {};
  final Map<String, int> _progressStars = {};
  static const int _maxStars = 3;

  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isInitialized) {
      _mediaRepository = context.read<MediaRepository>();
      _mediaFuture = _loadMedia();
      _childLockService = context.read<ChildLockService>();
      _feedbackService = context.read<MediaFeedbackService>();
      _isInitialized = true;
    }
  }

  Future<List<Map<String, dynamic>>> _loadMedia() async {
    final mediaItems = await _mediaRepository.fetchMedia(
      ageBracket: widget.ageBracket,
    );

    for (var index = 0; index < mediaItems.length; index++) {
      final item = mediaItems[index];
      final mediaId = (item['id'] ?? '').toString();
      if (mediaId.isEmpty) continue;
      final cachedPath = await _mediaRepository.getCachedPath(mediaId);
      if (cachedPath != null) {
        item['cached_path'] = cachedPath;
      }
      _progressStars[mediaId] = (index % _maxStars) + 1;
    }
    _mediaCatalog = mediaItems;
    return mediaItems;
  }

  @override
  void dispose() {
    if (_videoStatusListener != null && _videoController != null) {
      _videoController!.removeListener(_videoStatusListener!);
    }
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _playVideo(Map<String, dynamic> item) async {
    final mediaId = (item['id'] ?? '').toString();
    if (mediaId.isEmpty) return;

    if (_videoStatusListener != null && _videoController != null) {
      _videoController!.removeListener(_videoStatusListener!);
    }
    _videoController?.dispose();
    _chewieController?.dispose();

    _nowPlayingItem = item;
    if (!_feedbackSubmittedMediaIds.contains(mediaId)) {
      _feedbackPromptedMediaIds.remove(mediaId);
    }

    final localPath = item['cached_path'] as String?;
    if (localPath != null && await File(localPath).exists()) {
      _videoController = VideoPlayerController.file(File(localPath));
    } else {
      final videoUrl = item['video_url'] as String?;
      if (videoUrl == null || videoUrl.isEmpty) {
        _showSnack('Video link missing for this lesson.');
        return;
      }
      _videoController = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
    }

    _videoStatusListener = () => _handleVideoStatusChanged(mediaId);
    _videoController!.addListener(_videoStatusListener!);

    _videoController!.initialize().then((_) {
      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: false,
      );
      if (mounted) {
        setState(() {});
      }
    });
  }

  Future<void> _downloadMedia(Map<String, dynamic> item) async {
    final mediaId = (item['id'] ?? '').toString();
    final videoUrl = item['video_url'] as String?;
    if (mediaId.isEmpty || videoUrl == null) return;

    setState(() {
      _downloadProgress[mediaId] = 0;
    });
    try {
      final localPath = await _mediaRepository.downloadVideo(
        mediaId: mediaId,
        url: videoUrl,
        onProgress: (received, total) {
          if (total > 0) {
            setState(() {
              _downloadProgress[mediaId] = received / total;
            });
          }
        },
      );

      setState(() {
        item['cached_path'] = localPath;
        _downloadProgress.remove(mediaId);
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Lesson saved for offline viewing.')),
        );
      }
    } catch (error) {
      setState(() {
        _downloadProgress.remove(mediaId);
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not download lesson: $error')),
        );
      }
    }
  }

  Future<void> _removeDownload(Map<String, dynamic> item) async {
    final mediaId = (item['id'] ?? '').toString();
    if (mediaId.isEmpty) return;
    await _mediaRepository.removeCachedVideo(mediaId);
    setState(() {
      item.remove('cached_path');
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Offline copy removed.')),
      );
    }
  }

  Future<void> _removeDownloadById(String mediaId) async {
    final item = _mediaCatalog.firstWhere(
      (element) => (element['id'] ?? '').toString() == mediaId,
      orElse: () => {},
    );
    if (item.isNotEmpty) {
      await _removeDownload(item);
      return;
    }
    await _mediaRepository.removeCachedVideo(mediaId);
    if (mounted) {
      setState(() {});
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _handleVideoStatusChanged(String mediaId) {
    final controller = _videoController;
    if (controller == null || controller.value.duration == Duration.zero) {
      return;
    }
    if (_feedbackSubmittedMediaIds.contains(mediaId) ||
        _isFeedbackPromptVisible ||
        _feedbackPromptedMediaIds.contains(mediaId)) {
      return;
    }

    final value = controller.value;
    final remaining = value.duration - value.position;
    final isNearEnd = remaining <= const Duration(seconds: 1);
    if (isNearEnd &&
        !value.isPlaying &&
        value.position > Duration.zero &&
        controller.value.hasError == false) {
      _onPlaybackComplete(mediaId);
    }
  }

  Future<void> _onPlaybackComplete(String mediaId) async {
    if (_isFeedbackPromptVisible) return;
    _feedbackPromptedMediaIds.add(mediaId);
    _isFeedbackPromptVisible = true;

    final lessonTitle = (_nowPlayingItem?['title'] as String?) ?? 'this lesson';
    final result = await showPostClassFeedbackSheet(
      context,
      lessonTitle: lessonTitle,
    );

    _isFeedbackPromptVisible = false;
    if (!mounted) return;

    if (result == null) {
      _feedbackPromptedMediaIds.remove(mediaId);
      return;
    }

    final didSubmit = await _submitFeedback(
      mediaId: mediaId,
      result: result,
    );

    if (!didSubmit) {
      _feedbackPromptedMediaIds.remove(mediaId);
    }
  }

  Future<bool> _submitFeedback({
    required String mediaId,
    required LessonFeedbackResult result,
  }) async {
    final mediaAssetId = int.tryParse(mediaId);
    if (mediaAssetId == null) {
      _showSnack('Unable to send stars for this lesson right now.');
      return false;
    }

    try {
      await _feedbackService.submitFeedback(
        mediaAssetId: mediaAssetId,
        rating: result.rating,
        notes: result.notes,
      );
      _feedbackSubmittedMediaIds.add(mediaId);
      if (mounted) {
        setState(() {
          final clamped = result.rating.clamp(1, _maxStars).toInt();
          _progressStars[mediaId] = clamped;
        });
      }
      _showSnack('Asante! Your stars reached Teacher Cate.');
      return true;
    } catch (error) {
      _showSnack('Could not send stars: $error');
      return false;
    }
  }

  Future<void> _openDownloadsManager() async {
    final downloads = await _mediaRepository.listCachedDownloads();
    if (!mounted) return;

    final mediaLookup = {
      for (final item in _mediaCatalog)
        (item['id'] ?? '').toString(): item['title'] as String? ?? 'Lesson'
    };

    var downloadsList = List<CachedMediaDownload>.from(downloads);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewPadding.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Offline lessons',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Builder(builder: (context) {
                    final usedBytes = downloadsList.fold<int>(
                      0,
                      (sum, entry) => sum + entry.bytes,
                    );
                    return Text(
                      downloadsList.isEmpty
                          ? 'No lessons saved for offline playback yet.'
                          : '${downloadsList.length} lessons using ${_formatBytes(usedBytes)}.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    );
                  }),
                  const SizedBox(height: 16),
                  if (downloadsList.isEmpty)
                    const SizedBox.shrink()
                  else
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.4,
                      child: ListView.separated(
                        itemCount: downloadsList.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final entry = downloadsList[index];
                          final title = mediaLookup[entry.mediaId] ??
                              'Lesson ${entry.mediaId}';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(title),
                            subtitle: Text(
                              '${_formatBytes(entry.bytes)} • saved ${_formatRelative(entry.savedAt)}',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                await _removeDownloadById(entry.mediaId);
                                downloadsList = List.of(downloadsList)
                                  ..removeAt(index);
                                setSheetState(() {});
                              },
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    final fractionDigits = unitIndex == 0 ? 0 : 1;
    return '${value.toStringAsFixed(fractionDigits)} ${units[unitIndex]}';
  }

  String _formatRelative(DateTime savedAt) {
    final now = DateTime.now();
    final difference = now.difference(savedAt);
    if (difference.inDays >= 1) {
      return '${difference.inDays} day${difference.inDays == 1 ? '' : 's'} ago';
    }
    if (difference.inHours >= 1) {
      return '${difference.inHours} hour${difference.inHours == 1 ? '' : 's'} ago';
    }
    if (difference.inMinutes >= 1) {
      return '${difference.inMinutes} minute${difference.inMinutes == 1 ? '' : 's'} ago';
    }
    return 'Just now';
  }

  Future<void> _handleChildModeToggle() async {
    if (_childLockService.isChildModeEnabled) {
      await _attemptDisableChildMode();
      return;
    }

    if (!_childLockService.hasPin) {
      final newPin = await showCreatePinDialog(context);
      if (newPin == null) {
        _showSnack('Child mode requires a PIN.');
        return;
      }
      try {
        await _childLockService.setPin(newPin);
        _showSnack('PIN saved. Child mode ready.');
      } catch (error) {
        _showSnack(error.toString());
        return;
      }
    }

    await _childLockService.enableChildMode();
    _showSnack('Child mode enabled. Long-press the glowing corner to exit.');
  }

  Future<void> _attemptDisableChildMode() async {
    final pin = await showPinEntryDialog(
      context,
      title: 'Exit Child Mode',
      subtitle: 'Only parents should know this PIN.',
    );
    if (pin == null) {
      _showSnack('Child mode stays on until the PIN is entered.');
      return;
    }
    if (_childLockService.verifyPin(pin)) {
      await _childLockService.disableChildMode();
      _showSnack('Child mode disabled.');
    } else {
      _showSnack('Incorrect PIN. Try again.');
    }
  }

  Widget _buildProgressBadge(String mediaId) {
    final stars = _progressStars[mediaId] ?? 0;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(
              _maxStars,
              (index) {
                final isFilled = index < stars;
                return Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Icon(
                    isFilled ? Icons.star : Icons.star_border,
                    color: isFilled ? Colors.amber : Colors.grey,
                    size: 18,
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$stars/$_maxStars stars earned',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey[700],
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final childLock = context.watch<ChildLockService>();

    return ChildModeGuard(
      onRequestExit: _attemptDisableChildMode,
      child: WillPopScope(
        onWillPop: () async {
          if (childLock.isChildModeEnabled) {
            _showSnack(
              'Child mode is on. Long-press the glowing corner to exit.',
            );
            return false;
          }
          return true;
        },
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Class Library'),
            actions: [
              IconButton(
                tooltip: 'Teacher Dashboard',
                icon: const Icon(Icons.dashboard_customize_outlined),
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TeacherDashboardScreen(),
                    ),
                  );
                },
              ),
              IconButton(
                tooltip: 'Offline downloads',
                icon: const Icon(Icons.download_for_offline_outlined),
                onPressed: _openDownloadsManager,
              ),
              IconButton(
                tooltip: childLock.isChildModeEnabled
                    ? 'Disable Child Mode'
                    : 'Enable Child Mode',
                icon: Icon(
                  childLock.isChildModeEnabled ? Icons.lock : Icons.lock_open,
                ),
                onPressed: _handleChildModeToggle,
              ),
            ],
          ),
          body: FutureBuilder<List<Map<String, dynamic>>>(
            future: _mediaFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Could not load media. ${snapshot.error}'),
                );
              }

              final mediaItems = snapshot.data ?? [];

              if (mediaItems.isEmpty) {
                return const Center(
                  child: Text('More lessons coming soon!'),
                );
              }

              return Column(
                children: [
                  if (_chewieController != null &&
                      _chewieController!
                          .videoPlayerController.value.isInitialized)
                    AspectRatio(
                      aspectRatio: _chewieController!
                          .videoPlayerController.value.aspectRatio,
                      child: Chewie(controller: _chewieController!),
                    )
                  else
                    Container(
                      height: 200,
                      color: Colors.black12,
                      alignment: Alignment.center,
                      child: const Text('Select a lesson to play'),
                    ),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: mediaItems.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 12),
                      itemBuilder: (_, index) {
                        final item = mediaItems[index];
                        final mediaId = (item['id'] ?? '').toString();
                        final cachedPath = item['cached_path'] as String?;
                        final progress = _downloadProgress[mediaId];
                        final description =
                            item['description'] as String?;

                        return ListTile(
                          tileColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          leading: item['thumbnail_url'] != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: CachedNetworkImage(
                                    imageUrl:
                                        item['thumbnail_url'] as String,
                                    width: 80,
                                    height: 60,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Icon(Icons.play_circle_fill, size: 40),
                          title: Text(
                            item['title'] as String? ?? 'Unnamed Lesson',
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if ((description ?? '').isNotEmpty)
                                Text(description!),
                              _buildProgressBadge(mediaId),
                            ],
                          ),
                          onTap: () => _playVideo(item),
                          trailing: SizedBox(
                            width: 64,
                            child: progress != null
                                ? CircularProgressIndicator(value: progress)
                                : IconButton(
                                    icon: Icon(
                                      cachedPath != null
                                          ? Icons.download_done
                                          : Icons.download,
                                    ),
                                    onPressed: cachedPath != null
                                        ? () => _removeDownload(item)
                                        : () => _downloadMedia(item),
                                  ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
