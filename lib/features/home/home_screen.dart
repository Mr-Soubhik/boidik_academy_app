import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config.dart';

enum _Status { checking, reachable, unreachable, notConfigured }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  _Status _status = _Status.checking;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    if (!AppConfig.isConfigured) {
      setState(() => _status = _Status.notConfigured);
      return;
    }
    setState(() => _status = _Status.checking);

    _Status result;
    try {
      await Supabase.instance.client
          .from('classes')
          .select('id')
          .limit(1)
          .timeout(const Duration(seconds: 10));
      result = _Status.reachable;
    } on PostgrestException {
      // The server answered. It refuses anonymous reads on purpose,
      // so an error reply still proves the connection works.
      result = _Status.reachable;
    } catch (_) {
      result = _Status.unreachable;
    }

    if (!mounted) return;
    setState(() => _status = result);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, text) = switch (_status) {
      _Status.checking => (Icons.sync, 'Checking the server...'),
      _Status.reachable => (Icons.check_circle, 'Connected to the server'),
      _Status.unreachable => (
          Icons.error_outline,
          'Cannot reach the server. Check the internet and the keys.'
        ),
      _Status.notConfigured => (
          Icons.settings,
          'Add SUPABASE_URL and SUPABASE_ANON_KEY to the run command.'
        ),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Boi-Dik Academy')),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.menu_book_rounded, size: 72, color: scheme.primary),
                const SizedBox(height: 12),
                Text(
                  'Welcome',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  'Not signed in',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 28),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(icon, color: scheme.primary),
                      const SizedBox(width: 12),
                      Expanded(child: Text(text)),
                    ],
                  ),
                ),
                if (_status != _Status.checking) ...[
                  const SizedBox(height: 16),
                  FilledButton(onPressed: _check, child: const Text('Check again')),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
