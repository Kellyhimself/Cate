import 'package:flutter/material.dart';

class LessonFeedbackResult {
  const LessonFeedbackResult({
    required this.rating,
    this.notes,
  });

  final int rating;
  final String? notes;
}

Future<LessonFeedbackResult?> showPostClassFeedbackSheet(
  BuildContext context, {
  required String lessonTitle,
}) {
  return showModalBottomSheet<LessonFeedbackResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    builder: (sheetContext) {
      return _FeedbackSheet(lessonTitle: lessonTitle);
    },
  );
}

class _FeedbackSheet extends StatefulWidget {
  const _FeedbackSheet({required this.lessonTitle});

  final String lessonTitle;

  @override
  State<_FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends State<_FeedbackSheet> {
  final TextEditingController _notesController = TextEditingController();
  int? _selectedRating;

  @override
  void initState() {
    super.initState();
    _selectedRating = 3;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _handleStarTap(int rating) {
    setState(() {
      _selectedRating = rating;
    });
  }

  void _submit() {
    final rating = _selectedRating;
    if (rating == null) return;
    final result = LessonFeedbackResult(
      rating: rating,
      notes: _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    );
    Navigator.of(context).pop(result);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: bottomInset + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'How was "${widget.lessonTitle}"?',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close),
                tooltip: 'Skip for now',
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Tap the stars to show how much your little one enjoyed the class.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Center(
            child: Wrap(
              spacing: 16,
              children: List.generate(3, (index) {
                final rating = index + 1;
                final isSelected = _selectedRating == rating;
                return GestureDetector(
                  onTap: () => _handleStarTap(rating),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.amber.withOpacity(0.2)
                          : Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isSelected ? Colors.amber : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      Icons.star,
                      color: isSelected ? Colors.amber : Colors.grey,
                      size: isSelected ? 48 : 40,
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 3,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Tell Mum anything special (optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _selectedRating == null ? null : _submit,
              child: const Text('Send Stars'),
            ),
          ),
        ],
      ),
    );
  }
}

