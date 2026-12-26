import 'package:supabase_flutter/supabase_flutter.dart';

class Me {
  const Me({required this.name, required this.role});

  final String name;

  /// admin, teacher, student, or none when no role is assigned yet.
  final String role;
}

class AuthService {
  AuthService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static Future<void> signIn(String id, String password) async {
    await _client.auth.signInWithPassword(email: id.trim(), password: password);
  }

  static Future<void> signOut() => _client.auth.signOut();

  /// Reads the signed-in user's own name and role. The database rules let a
  /// user read only their own rows, so this cannot return anyone else's data.
  static Future<Me> loadMe() async {
    final uid = _client.auth.currentUser!.id;

    final roleRows =
        await _client.from('user_roles').select('role').eq('user_id', uid);
    final roles = roleRows.map((r) => r['role'] as String).toSet();

    final profile = await _client
        .from('profiles')
        .select('full_name')
        .eq('id', uid)
        .maybeSingle();

    final role = ['admin', 'teacher', 'student']
        .firstWhere(roles.contains, orElse: () => 'none');

    return Me(name: (profile?['full_name'] as String?) ?? 'User', role: role);
  }
}
