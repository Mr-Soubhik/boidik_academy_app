import 'package:material_ui/material_ui.dart';

import 'admin_service.dart';

class MissingSheetsScreen extends StatefulWidget {
  const MissingSheetsScreen({super.key});

  @override
  State<MissingSheetsScreen> createState() => _MissingSheetsScreenState();
}

class _MissingSheetsScreenState extends State<MissingSheetsScreen> {
  late Future<List<MissingSheet>> _future = AdminService.missingSheets();

  void _reload() => setState(() => _future = AdminService.missingSheets());

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Missing sheets today')),
      body: FutureBuilder<List<MissingSheet>>(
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
                  const Text('Could not load the list.'),
                  const SizedBox(height: 12),
                  FilledButton(onPressed: _reload, child: const Text('Try again')),
                ],
              ),
            );
          }

          final items = snapshot.data!;
          if (items.isEmpty) {
            return const Center(child: Text('Every lecture today has a sheet.'));
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final m = items[i];
                final phone = m.teacherPhone;
                return ListTile(
                  title: Text(m.title),
                  subtitle: Text(
                    '${m.teacherName} · ${m.timeRange}'
                    '${phone == null || phone.isEmpty ? '' : '\n$phone'}',
                  ),
                  isThreeLine: phone != null && phone.isNotEmpty,
                  trailing: Text(
                    m.ended ? 'Missing' : 'Not ended',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: m.ended ? scheme.error : null,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
