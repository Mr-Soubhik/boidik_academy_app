import 'package:supabase_flutter/supabase_flutter.dart';

class SubjectAttendance {
  const SubjectAttendance({
    required this.subject,
    required this.total,
    required this.present,
  });

  final String subject;
  final int total;
  final int present;

  double get fraction => total == 0 ? 0 : present / total;
}

class RecentMark {
  const RecentMark({
    required this.date,
    required this.subject,
    required this.present,
  });

  final DateTime date;
  final String subject;
  final bool present;
}

class StudentAttendanceService {
  StudentAttendanceService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static String _d(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// The signed-in student's own attendance by subject. Other students' data is
  /// never returned, because the database function finds the student from the login.
  static Future<List<SubjectAttendance>> summary(DateTime from, DateTime to) async {
    final rows = await _client.rpc('my_attendance_summary', params: {
      'p_from': _d(from),
      'p_to': _d(to),
    }) as List<dynamic>;
    return rows.map((row) {
      final m = row as Map<String, dynamic>;
      return SubjectAttendance(
        subject: m['subject_name'] as String,
        total: m['total'] as int,
        present: m['present'] as int,
      );
    }).toList();
  }

  static Future<List<RecentMark>> recent({int limit = 15}) async {
    final rows = await _client
        .rpc('my_attendance_recent', params: {'p_limit': limit}) as List<dynamic>;
    return rows.map((row) {
      final m = row as Map<String, dynamic>;
      return RecentMark(
        date: DateTime.parse(m['lecture_date'] as String),
        subject: m['subject_name'] as String,
        present: m['status'] == 'present',
      );
    }).toList();
  }
}
