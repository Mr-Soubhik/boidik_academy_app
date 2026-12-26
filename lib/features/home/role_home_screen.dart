import 'package:material_ui/material_ui.dart';

import '../admin/approvals_screen.dart';
import '../admin/missing_sheets_screen.dart';
import '../attendance/my_attendance_screen.dart';
import '../attendance/todays_lectures_screen.dart';
import '../auth/auth_service.dart';

class RoleHomeScreen extends StatefulWidget {
  const RoleHomeScreen({super.key});

  @override
  State<RoleHomeScreen> createState() => _RoleHomeScreenState();
}

class _RoleHomeScreenState extends State<RoleHomeScreen> {
  late Future<Me> _me = AuthService.loadMe();

  static const _items = {
    'admin': ['Approvals', 'Missing sheets', 'Payments', 'Routine and lectures'],
    'teacher': ['Today’s lectures', 'Marks'],
    'student': ['Today’s lectures', 'My attendance', 'Fees and receipts'],
  };

  /// Screens that exist so far. Everything else shows "Soon".
  static Widget Function()? _screenFor(String role, String item) {
    if (role == 'teacher' && item == 'Today’s lectures') {
      return () => const TodaysLecturesScreen();
    }
    if (role == 'student' && item == 'My attendance') {
      return () => const MyAttendanceScreen();
    }
    if (role == 'admin' && item == 'Approvals') {
      return () => const ApprovalsScreen();
    }
    if (role == 'admin' && item == 'Missing sheets') {
      return () => const MissingSheetsScreen();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Boi-Dik Academy'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: AuthService.signOut,
          ),
        ],
      ),
      body: FutureBuilder<Me>(
        future: _me,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not load your account.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () =>
                        setState(() => _me = AuthService.loadMe()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }

          final me = snapshot.data!;
          final items = _items[me.role];

          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Hello, ${me.name}',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: Chip(
                  label: Text(me.role == 'none' ? 'No role yet' : me.role),
                ),
              ),
              const SizedBox(height: 24),
              if (items == null)
                const Text('No role is assigned to your account yet. Ask the admin.')
              else
                for (final item in items)
                  Builder(builder: (context) {
                    final screen = _screenFor(me.role, item);
                    return ListTile(
                      leading: Icon(
                        screen != null ? Icons.event_available : Icons.hourglass_empty,
                      ),
                      title: Text(item),
                      trailing: screen != null
                          ? const Icon(Icons.chevron_right)
                          : const Text('Soon'),
                      onTap: screen == null
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => screen()),
                              ),
                    );
                  }),
            ],
          );
        },
      ),
    );
  }
}
