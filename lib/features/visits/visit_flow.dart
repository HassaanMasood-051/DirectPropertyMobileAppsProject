import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/theme.dart';
import 'visit_service.dart';

class VisitPick {
  final DateTime when;
  final String note;
  const VisitPick(this.when, this.note);
}

/// Opens the date + time dialog. Returns null if cancelled.
Future<VisitPick?> pickVisitTime(
  BuildContext context, {
  String title = 'Schedule a visit',
  bool askNote = true,
}) {
  return showDialog<VisitPick>(
    context: context,
    builder: (_) => _VisitDialog(title: title, askNote: askNote),
  );
}

/// Full flow used from the chat screen: pick a time, then send the request.
Future<void> requestVisitFlow(BuildContext context, String propertyId) async {
  final pick = await pickVisitTime(context);
  if (pick == null || !context.mounted) return;
  final messenger = ScaffoldMessenger.of(context);
  try {
    await VisitService()
        .request(propertyId, pick.when, pick.note.isEmpty ? null : pick.note);
    messenger.showSnackBar(const SnackBar(
        content: Text('Visit requested. The owner will answer here in the chat.')));
  } on PostgrestException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  } catch (_) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Could not send the request. Try again.')));
  }
}

class _VisitDialog extends StatefulWidget {
  final String title;
  final bool askNote;
  const _VisitDialog({required this.title, required this.askNote});

  @override
  State<_VisitDialog> createState() => _VisitDialogState();
}

class _VisitDialogState extends State<_VisitDialog> {
  DateTime? _date;
  TimeOfDay? _time;
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: _date ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 11, minute: 0),
    );
    if (t != null) setState(() => _time = t);
  }

  void _submit() {
    if (_date == null || _time == null) {
      setState(() => _error = 'Choose a date and a time');
      return;
    }
    final when = DateTime(
        _date!.year, _date!.month, _date!.day, _time!.hour, _time!.minute);
    if (!when.isAfter(DateTime.now())) {
      setState(() => _error = 'Pick a time in the future');
      return;
    }
    Navigator.pop(context, VisitPick(when, _note.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = _date == null
        ? 'Choose date'
        : '${_date!.day}/${_date!.month}/${_date!.year}';
    final timeLabel = _time == null ? 'Choose time' : _time!.format(context);

    return AlertDialog(
      backgroundColor: AppColors.surface,
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46)),
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined, size: 18),
              label: Text(dateLabel),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46)),
              onPressed: _pickTime,
              icon: const Icon(Icons.access_time, size: 18),
              label: Text(timeLabel),
            ),
            if (widget.askNote) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _note,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: 'Note for the owner (optional)',
                  hintStyle: const TextStyle(color: AppColors.textMuted),
                  filled: true,
                  fillColor: AppColors.background,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(_error!, style: const TextStyle(color: AppColors.red)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        TextButton(onPressed: _submit, child: const Text('Send')),
      ],
    );
  }
}