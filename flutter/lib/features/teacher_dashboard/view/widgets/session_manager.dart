import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/session_booking.dart';
import '../../service/teacher_sessions_service.dart';
import 'dashboard_utils.dart';

class SessionManager extends StatefulWidget {
  const SessionManager({super.key});

  @override
  State<SessionManager> createState() => _SessionManagerState();
}

class _SessionManagerState extends State<SessionManager> {
  late TeacherSessionsService _sessionsService;
  Future<List<SessionBooking>>? _sessionsFuture;
  SessionStatus? _filter;
  bool _didInit = false;

  static const _ageBracketOptions = ['playgroup', 'pp1', 'pp2'];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInit) {
      _sessionsService = context.read<TeacherSessionsService>();
      _sessionsFuture = _sessionsService.fetchSessions();
      _didInit = true;
    }
  }

  Future<void> _loadSessions() async {
    setState(() {
      _sessionsFuture = _sessionsService.fetchSessions(status: _filter);
    });
    await _sessionsFuture;
  }

  Future<void> _createSession() async {
    final result = await showModalBottomSheet<_SessionFormResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SessionFormSheet(
        ageBracketOptions: _ageBracketOptions,
      ),
    );
    if (result == null) return;

    try {
      await _sessionsService.createSession(
        title: result.title,
        description: result.description,
        date: result.date,
        ageBracket: result.ageBracket,
        capacity: result.capacity,
        startTime: result.startTime,
        endTime: result.endTime,
        location: result.location,
      );
      await _loadSessions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session created.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not create session: $error')),
      );
    }
  }

  Future<void> _editSession(SessionBooking session) async {
    final result = await showModalBottomSheet<_SessionFormResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SessionFormSheet(
        ageBracketOptions: _ageBracketOptions,
        initial: session,
      ),
    );
    if (result == null) return;

    try {
      await _sessionsService.updateSession(
        session.id,
        title: result.title,
        description: result.description,
        date: result.date,
        ageBracket: result.ageBracket,
        capacity: result.capacity,
        startTime: result.startTime,
        endTime: result.endTime,
        location: result.location,
      );
      await _loadSessions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session updated.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update session: $error')),
      );
    }
  }

  Future<void> _changeStatus(SessionBooking session, SessionStatus status) async {
    try {
      await _sessionsService.updateSession(
        session.id,
        status: status,
      );
      await _loadSessions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Session marked as ${status.label.toLowerCase()}.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update status: $error')),
      );
    }
  }

  Future<void> _deleteSession(SessionBooking session) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete session'),
        content: Text('Remove "${session.title}" from the schedule?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _sessionsService.deleteSession(session.id);
      await _loadSessions();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session deleted.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete session: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<SessionBooking>>(
      future: _sessionsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return DashboardErrorState(
            error: snapshot.error.toString(),
            onRetry: _loadSessions,
          );
        }
        final sessions = snapshot.data ?? [];
        return RefreshIndicator(
          onRefresh: _loadSessions,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                children: [
                  FilledButton.icon(
                    onPressed: _createSession,
                    icon: const Icon(Icons.add),
                    label: const Text('New session'),
                  ),
                  const SizedBox(width: 16),
                  DropdownButton<SessionStatus?>(
                    value: _filter,
                    hint: const Text('Filter status'),
                    onChanged: (value) {
                      setState(() {
                        _filter = value;
                      });
                      _loadSessions();
                    },
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('All statuses'),
                      ),
                      for (final status in SessionStatus.values)
                        DropdownMenuItem(
                          value: status,
                          child: Text(status.label),
                        ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (sessions.isEmpty)
                const _EmptyStateCard(
                  icon: Icons.event_busy_outlined,
                  title: 'No sessions scheduled',
                  message: 'Create your first physical session to start inviting parents.',
                )
              else
                ...sessions.map(
                  (session) => _SessionCard(
                    session: session,
                    onEdit: () => _editSession(session),
                    onDelete: () => _deleteSession(session),
                    onStatusChange: (status) => _changeStatus(session, status),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SessionFormResult {
  _SessionFormResult({
    required this.title,
    required this.description,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.ageBracket,
    required this.capacity,
    required this.location,
  });

  final String title;
  final String description;
  final DateTime date;
  final TimeOfDay startTime;
  final TimeOfDay endTime;
  final String ageBracket;
  final int capacity;
  final String location;
}

class _SessionFormSheet extends StatefulWidget {
  const _SessionFormSheet({
    required this.ageBracketOptions,
    this.initial,
  });

  final List<String> ageBracketOptions;
  final SessionBooking? initial;

  @override
  State<_SessionFormSheet> createState() => _SessionFormSheetState();
}

class _SessionFormSheetState extends State<_SessionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descriptionController;
  late TextEditingController _locationController;
  late DateTime _date;
  late TimeOfDay _startTime;
  late TimeOfDay _endTime;
  late String _ageBracket;
  late int _capacity;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _titleController = TextEditingController(text: initial?.title ?? '');
    _descriptionController =
        TextEditingController(text: initial?.description ?? '');
    _locationController = TextEditingController(text: initial?.location ?? '');
    _date = initial?.date ?? DateTime.now();
    _startTime = initial?.startTime ?? const TimeOfDay(hour: 10, minute: 0);
    _endTime = initial?.endTime ?? const TimeOfDay(hour: 11, minute: 0);
    _ageBracket = initial?.ageBracket ?? widget.ageBracketOptions.first;
    _capacity = initial?.capacity ?? 20;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _date = picked;
      });
    }
  }

  Future<void> _pickStartTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null) {
      setState(() {
        _startTime = picked;
      });
    }
  }

  Future<void> _pickEndTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _endTime,
    );
    if (picked != null) {
      setState(() {
        _endTime = picked;
      });
    }
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) return;
    if (_timeOfDayToMinutes(_endTime) <= _timeOfDayToMinutes(_startTime)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End time must be after the start time.')),
      );
      return;
    }

    Navigator.of(context).pop(
      _SessionFormResult(
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        date: _date,
        startTime: _startTime,
        endTime: _endTime,
        ageBracket: _ageBracket,
        capacity: _capacity,
        location: _locationController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final title = widget.initial == null ? 'Create session' : 'Edit session';

    return Padding(
      padding: EdgeInsets.only(
        bottom: bottomInset,
        left: 24,
        right: 24,
        top: 24,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Session title',
                ),
                validator: (value) =>
                    value == null || value.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _DateTile(
                      label: 'Date',
                      value: DateFormat('MMM d, yyyy').format(_date),
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DateTile(
                      label: 'Start',
                      value: _formatTimeOfDay(_startTime),
                      onTap: _pickStartTime,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _DateTile(
                      label: 'End',
                      value: _formatTimeOfDay(_endTime),
                      onTap: _pickEndTime,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _ageBracket,
                decoration: const InputDecoration(labelText: 'Age bracket'),
                items: widget.ageBracketOptions
                    .map(
                      (value) => DropdownMenuItem<String>(
                        value: value,
                        child: Text(formatPlanLabel(value)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _ageBracket = value;
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: _capacity.toString(),
                      decoration: const InputDecoration(
                        labelText: 'Capacity',
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) {
                        final parsed = int.tryParse(value ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Enter a valid number';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        final parsed = int.tryParse(value);
                        if (parsed != null) {
                          _capacity = parsed;
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Location (optional)',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: const Text('Save session'),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  static int _timeOfDayToMinutes(TimeOfDay time) => time.hour * 60 + time.minute;

  static String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $suffix';
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: theme.colorScheme.onSurface.withOpacity(0.1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.session,
    required this.onEdit,
    required this.onDelete,
    required this.onStatusChange,
  });

  final SessionBooking session;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final ValueChanged<SessionStatus> onStatusChange;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateLabel = DateFormat('EEE, MMM d').format(session.date);
    final start = _formatTime(session.startTime);
    final end = _formatTime(session.endTime);
    final slots = '${session.availableSlots}/${session.capacity}';

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        session.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$dateLabel • $start–$end • ${formatPlanLabel(session.ageBracket)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  decoration: BoxDecoration(
                    color: session.status.color(theme).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  child: Text(
                    session.status.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: session.status.color(theme),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (session.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(session.description),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _InfoChip(
                  icon: Icons.event_seat_outlined,
                  label: 'Slots',
                  value: slots,
                ),
                if (session.location.isNotEmpty)
                  _InfoChip(
                    icon: Icons.location_on_outlined,
                    label: 'Location',
                    value: session.location,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 12),
                TextButton.icon(
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Delete'),
                ),
                const Spacer(),
                PopupMenuButton<SessionStatus>(
                  onSelected: onStatusChange,
                  itemBuilder: (context) => SessionStatus.values
                      .map(
                        (status) => PopupMenuItem<SessionStatus>(
                          value: status,
                          child: Text(status.label),
                        ),
                      )
                      .toList(),
                  child: TextButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.swap_horiz),
                    label: const Text('Change status'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $suffix';
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceVariant.withOpacity(0.4),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(
            '$label: ',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(value, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.6),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
