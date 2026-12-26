import 'package:material_ui/material_ui.dart';

import 'student_attendance_service.dart';

class MyAttendanceScreen extends StatefulWidget {
  const MyAttendanceScreen({super.key});

  @override
  State<MyAttendanceScreen> createState() => _MyAttendanceScreenState();
}

class _Data {
  const _Data(this.month, this.overall, this.recent);

  final List<SubjectAttendance> month;
  final List<SubjectAttendance> overall;
  final List<RecentMark> recent;
}

class _MyAttendanceScreenState extends State<MyAttendanceScreen> {
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  late Future<_Data> _future = _load();

  Future<_Data> _load() async {
    final from = DateTime(_month.year, _month.month, 1);
    final to = DateTime(_month.year, _month.month + 1, 0);
    final (month, overall, recent) = await (
      StudentAttendanceService.summary(from, to),
      StudentAttendanceService.summary(DateTime(2000), DateTime(2100, 12, 31)),
      StudentAttendanceService.recent(),
    ).wait;
    return _Data(month, overall, recent);
  }

  void _shift(int delta) {
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      _future = _load();
    });
  }

  static String _percent(int present, int total) =>
      total == 0 ? '-' : '${(present * 100 / total).round()}%';

  static int _sum(List<SubjectAttendance> rows, int Function(SubjectAttendance) pick) =>
      rows.fold(0, (a, r) => a + pick(r));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final isCurrentMonth = _month.year == now.year && _month.month == now.month;

    return Scaffold(
      appBar: AppBar(title: const Text('My attendance')),
      body: FutureBuilder<_Data>(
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
                  const Text('Could not load your attendance.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => setState(() => _future = _load()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }

          final data = snapshot.data!;
          final overallPresent = _sum(data.overall, (r) => r.present);
          final overallTotal = _sum(data.overall, (r) => r.total);
          final monthPresent = _sum(data.month, (r) => r.present);
          final monthTotal = _sum(data.month, (r) => r.total);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      _percent(overallPresent, overallTotal),
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    Text('Overall · $overallPresent of $overallTotal lectures'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    tooltip: 'Previous month',
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => _shift(-1),
                  ),
                  Text(
                    '${_months[_month.month - 1]} ${_month.year}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  IconButton(
                    tooltip: 'Next month',
                    icon: const Icon(Icons.chevron_right),
                    onPressed: isCurrentMonth ? null : () => _shift(1),
                  ),
                ],
              ),
              if (data.month.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('No lectures recorded this month.')),
                )
              else ...[
                Text(
                  'This month: ${_percent(monthPresent, monthTotal)} · $monthPresent of $monthTotal',
                ),
                const SizedBox(height: 8),
                for (final r in data.month)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(r.subject,
                                style: Theme.of(context).textTheme.titleSmall),
                            Text(
                                '${r.present}/${r.total} · ${_percent(r.present, r.total)}'),
                          ],
                        ),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: r.fraction,
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                  ),
              ],
              const SizedBox(height: 24),
              Text('Recent', style: Theme.of(context).textTheme.titleMedium),
              if (data.recent.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Nothing recorded yet.'),
                ),
              for (final m in data.recent)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(m.subject),
                  subtitle: Text(
                    '${m.date.day} ${_months[m.date.month - 1].substring(0, 3)} ${m.date.year}',
                  ),
                  trailing: Text(
                    m.present ? 'Present' : 'Absent',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: m.present ? scheme.primary : scheme.error,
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
