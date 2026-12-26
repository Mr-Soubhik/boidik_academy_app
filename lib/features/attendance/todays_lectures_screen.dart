import 'package:material_ui/material_ui.dart';

import 'attendance_service.dart';
import 'attendance_sheet_screen.dart';

class TodaysLecturesScreen extends StatefulWidget {
  const TodaysLecturesScreen({super.key});

  @override
  State<TodaysLecturesScreen> createState() => _TodaysLecturesScreenState();
}

class _TodaysLecturesScreenState extends State<TodaysLecturesScreen> {
  late Future<List<TodayLecture>> _future = AttendanceService.todaysLectures();

  void _reload() => setState(() => _future = AttendanceService.todaysLectures());

  Future<void> _open(TodayLecture lecture) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => AttendanceSheetScreen(lecture: lecture)),
    );
    if (saved == true) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Today’s lectures')),
      body: FutureBuilder<List<TodayLecture>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load your lectures.'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _reload, child: const Text('Try again')),
                ],
              ),
            );
          }

          final lectures = snapshot.data!;
          if (lectures.isEmpty) {
            return const Center(child: Text('No lectures today.'));
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: lectures.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final l = lectures[i];
                final canTake = !l.cancelled && !l.attendanceTaken;

                Widget trailing;
                if (l.cancelled) {
                  trailing = const Chip(label: Text('Cancelled'));
                } else if (l.attendanceTaken) {
                  trailing = Icon(Icons.check_circle, color: scheme.primary);
                } else {
                  trailing = const Icon(Icons.chevron_right);
                }

                return ListTile(
                  title: Text(l.title),
                  subtitle: Text(l.timeRange),
                  trailing: trailing,
                  onTap: canTake ? () => _open(l) : null,
                );
              },
            ),
          );
        },
      ),
    );
  }
}
