import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'attendance_service.dart';
import 'location_service.dart';

class AttendanceSheetScreen extends StatefulWidget {
  const AttendanceSheetScreen({super.key, required this.lecture});

  final TodayLecture lecture;

  @override
  State<AttendanceSheetScreen> createState() => _AttendanceSheetScreenState();
}

class _AttendanceSheetScreenState extends State<AttendanceSheetScreen> {
  late Future<List<RosterStudent>> _roster =
      AttendanceService.roster(widget.lecture.id);

  /// Everyone starts as present. The teacher taps only the absent students.
  final Set<String> _absent = {};
  bool _saving = false;

  Future<void> _save(List<RosterStudent> students) async {
    final absentCount = _absent.length;
    final presentCount = students.length - absentCount;

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Save attendance?'),
        content: Text(
          'Present: $presentCount\nAbsent: $absentCount\n\n'
          'You cannot change this after saving.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _saving = true);

    // Read the location first. If it fails, the teacher may still save,
    // and the sheet is flagged for the admin.
    LocationReading? reading;
    try {
      reading = await LocationService.read();
    } on LocationProblem catch (e) {
      if (!mounted) return;
      final saveAnyway = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Location problem'),
          content: Text('${e.message}\n\nSave without location? The admin will be told.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Save anyway'),
            ),
          ],
        ),
      );
      if (saveAnyway != true || !mounted) {
        if (mounted) setState(() => _saving = false);
        return;
      }
    }

    try {
      final result = await AttendanceService.save(
        widget.lecture.id,
        _absent.toList(),
        location: reading,
      );
      if (!mounted) return;
      final note = result.reviewStatus == 'pending_admin'
          ? ' It is waiting for admin approval.'
          : result.locationResult != 'ok'
              ? ' Location was not confirmed.'
              : '';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Saved. Present ${result.present}, absent ${result.absent}.$note',
        ),
      ));
      Navigator.of(context).pop(true);
    } on PostgrestException catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save. Check your internet.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lecture.title),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(24),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              widget.lecture.timeRange,
              style: TextStyle(color: scheme.onPrimary.withValues(alpha: 0.85)),
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<RosterStudent>>(
        future: _roster,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load the student list.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => setState(() =>
                        _roster = AttendanceService.roster(widget.lecture.id)),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }

          final students = snapshot.data!;
          if (students.isEmpty) {
            return const Center(child: Text('No students in this class.'));
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: students.length,
                  itemBuilder: (context, i) {
                    final s = students[i];
                    final isAbsent = _absent.contains(s.id);
                    return ListTile(
                      tileColor: isAbsent ? scheme.errorContainer : null,
                      leading: CircleAvatar(child: Text(s.rollNo?.toString() ?? '-')),
                      title: Text(s.name),
                      subtitle: Text(s.admissionNo),
                      trailing: Text(
                        isAbsent ? 'Absent' : 'Present',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isAbsent ? scheme.error : scheme.primary,
                        ),
                      ),
                      onTap: _saving
                          ? null
                          : () => setState(() {
                                if (!_absent.remove(s.id)) _absent.add(s.id);
                              }),
                    );
                  },
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Present ${students.length - _absent.length} · Absent ${_absent.length}',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _saving ? null : () => _save(students),
                        child: _saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Review and save'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
