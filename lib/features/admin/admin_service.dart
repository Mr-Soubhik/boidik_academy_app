import 'package:supabase_flutter/supabase_flutter.dart';

class ReviewItem {
  const ReviewItem({
    required this.sessionId,
    required this.date,
    required this.className,
    required this.subjectName,
    required this.teacherName,
    required this.startsAt,
    required this.endsAt,
    required this.waiting,
    required this.locationResult,
    required this.distanceM,
    required this.offTime,
    required this.present,
    required this.absent,
  });

  final String sessionId;
  final DateTime date;
  final String className;
  final String subjectName;
  final String teacherName;
  final String startsAt;
  final String endsAt;

  /// True when the admin must approve or reject it. False means saved but flagged.
  final bool waiting;
  final String locationResult;
  final int? distanceM;
  final bool offTime;
  final int present;
  final int absent;

  String get title => '$subjectName · $className';
  String get timeRange => '${_hm(startsAt)} - ${_hm(endsAt)}';

  String get locationText {
    switch (locationResult) {
      case 'ok':
        return 'Location confirmed';
      case 'outside':
        return distanceM == null
            ? 'Outside the institute'
            : 'Outside the institute (${distanceM}m away)';
      case 'low_accuracy':
        return 'Weak GPS signal';
      case 'mocked':
        return 'Fake location detected';
      case 'stale':
        return 'Old location reading';
      case 'not_provided':
        return 'No location sent';
      case 'no_school_point':
        return 'Institute location is not set';
      default:
        return locationResult;
    }
  }

  static String _hm(String t) => t.length >= 5 ? t.substring(0, 5) : t;
}

class MissingSheet {
  const MissingSheet({
    required this.lectureId,
    required this.className,
    required this.subjectName,
    required this.teacherName,
    required this.teacherPhone,
    required this.startsAt,
    required this.endsAt,
    required this.ended,
  });

  final String lectureId;
  final String className;
  final String subjectName;
  final String teacherName;
  final String? teacherPhone;
  final String startsAt;
  final String endsAt;
  final bool ended;

  String get title => '$subjectName · $className';
  String get timeRange => '${_hm(startsAt)} - ${_hm(endsAt)}';

  static String _hm(String t) => t.length >= 5 ? t.substring(0, 5) : t;
}

class AdminService {
  AdminService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static Future<List<ReviewItem>> review() async {
    final rows = await _client.rpc('admin_attendance_review') as List<dynamic>;
    return rows.map((row) {
      final m = row as Map<String, dynamic>;
      return ReviewItem(
        sessionId: m['session_id'] as String,
        date: DateTime.parse(m['lecture_date'] as String),
        className: m['class_name'] as String,
        subjectName: m['subject_name'] as String,
        teacherName: m['teacher_name'] as String,
        startsAt: m['starts_at'] as String,
        endsAt: m['ends_at'] as String,
        waiting: m['review_status'] == 'pending_admin',
        locationResult: m['location_result'] as String,
        distanceM: m['distance_m'] as int?,
        offTime: m['off_time'] as bool,
        present: m['present'] as int,
        absent: m['absent'] as int,
      );
    }).toList();
  }

  static Future<List<MissingSheet>> missingSheets() async {
    final rows = await _client.rpc('admin_missing_sheets') as List<dynamic>;
    return rows.map((row) {
      final m = row as Map<String, dynamic>;
      return MissingSheet(
        lectureId: m['lecture_id'] as String,
        className: m['class_name'] as String,
        subjectName: m['subject_name'] as String,
        teacherName: m['teacher_name'] as String,
        teacherPhone: m['teacher_phone'] as String?,
        startsAt: m['starts_at'] as String,
        endsAt: m['ends_at'] as String,
        ended: m['ended'] as bool,
      );
    }).toList();
  }

  /// Approving counts the sheet. Rejecting removes it so the teacher takes it again.
  static Future<void> decide(String sessionId, {required bool approve, String? note}) async {
    await _client.rpc('admin_review_attendance', params: {
      'p_session': sessionId,
      'p_approve': approve,
      'p_note': note,
    });
  }
}
