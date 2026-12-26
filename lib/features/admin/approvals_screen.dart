import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'admin_service.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  late Future<List<ReviewItem>> _future = AdminService.review();
  String? _busyId;

  void _reload() => setState(() => _future = AdminService.review());

  void _say(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _approve(ReviewItem item) async {
    setState(() => _busyId = item.sessionId);
    try {
      await AdminService.decide(item.sessionId, approve: true);
      if (!mounted) return;
      _say('Approved.');
      _reload();
    } on PostgrestException catch (e) {
      if (mounted) _say(e.message);
    } catch (_) {
      if (mounted) _say('Could not save. Check your internet.');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _reject(ReviewItem item) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Reject this sheet?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('The teacher will have to take attendance again.'),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Reason',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, controller.text.trim()),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || !mounted) return;
    if (reason.isEmpty) {
      _say('Write a reason to reject.');
      return;
    }

    setState(() => _busyId = item.sessionId);
    try {
      await AdminService.decide(item.sessionId, approve: false, note: reason);
      if (!mounted) return;
      _say('Rejected. The teacher can take it again.');
      _reload();
    } on PostgrestException catch (e) {
      if (mounted) _say(e.message);
    } catch (_) {
      if (mounted) _say('Could not save. Check your internet.');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Widget _card(ReviewItem item) {
    final scheme = Theme.of(context).colorScheme;
    final busy = _busyId == item.sessionId;
    final problems = [
      item.locationText,
      if (item.offTime) 'Saved outside lecture time',
    ];

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${item.teacherName} · ${item.date.day} ${_months[item.date.month - 1]} · ${item.timeRange}',
            ),
            const SizedBox(height: 4),
            Text('Present ${item.present} · Absent ${item.absent}'),
            const SizedBox(height: 8),
            for (final p in problems)
              Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: scheme.error),
                  const SizedBox(width: 6),
                  Expanded(child: Text(p)),
                ],
              ),
            if (item.waiting) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: busy ? null : () => _reject(item),
                    child: const Text('Reject'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: busy ? null : () => _approve(item),
                    child: busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Approve'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Approvals')),
      body: FutureBuilder<List<ReviewItem>>(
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
          final waiting = items.where((i) => i.waiting).toList();
          final flagged = items.where((i) => !i.waiting).toList();

          if (items.isEmpty) {
            return const Center(child: Text('Nothing needs your attention.'));
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (waiting.isNotEmpty) ...[
                  Text('Waiting for your approval (${waiting.length})',
                      style: Theme.of(context).textTheme.titleMedium),
                  for (final i in waiting) _card(i),
                  const SizedBox(height: 16),
                ],
                if (flagged.isNotEmpty) ...[
                  Text('Saved with a warning (${flagged.length})',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text('These already count. Check them if something looks wrong.'),
                  for (final i in flagged) _card(i),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
