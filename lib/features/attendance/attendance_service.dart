import 'package:supabase_flutter/supabase_flutter.dart';

import 'location_service.dart';

class TodayLecture {
  const TodayLecture({
    required this.id,
    required this.className,
    required this.subjectName,
    required this.startsAt,
    required this.endsAt,
    required this.cancelled,
    required this.attendanceTaken,
  });

  final String id;
  final String className;
  final String subjectName;
  final String startsAt;
  final String endsAt;
  final bool cancelled;
  final bool attendanceTaken;

  String get title => '$subjectName · $className';
  String get timeRange => '${_hm(startsAt)} - ${_hm(endsAt)}';

  static String _hm(String t) => t.length >= 5 ? t.substring(0, 5) : t;
}

class RosterStudent {
  const RosterStudent({
    required this.id,
    required this.rollNo,
    required this.name,
    required this.admissionNo,
  });

  final String id;
  final int? rollNo;
  final String name;
  final String admissionNo;
}

class SaveResult {
  const SaveResult({
    required this.reviewStatus,
    required this.locationResult,
    required this.present,
    required this.absent,
  });

  final String reviewStatus;
  final String locationResult;
  final int present;
  final int absent;
}

class AttendanceService {
  AttendanceService._();

  static SupabaseClient get _client => Supabase.instance.client;

  static Future<List<TodayLecture>> todaysLectures() async {
    final rows = await _client.rpc('my_lectures_today') as List<dynamic>;
    return rows.map((row) {
      final m = row as Map<String, dynamic>;
      return TodayLecture(
        id: m['lecture_id'] as String,
        className: m['class_name'] as String,
        subjectName: m['subject_name'] as String,
        startsAt: m['starts_at'] as String,
        endsAt: m['ends_at'] as String,
        cancelled: m['status'] == 'cancelled',
        attendanceTaken: m['attendance_taken'] as bool,
      );
    }).toList();
  }

  static Future<List<RosterStudent>> roster(String lectureId) async {
    final rows = await _client
        .rpc('lecture_roster', params: {'p_lecture': lectureId}) as List<dynamic>;
    return rows.map((row) {
      final m = row as Map<String, dynamic>;
      return RosterStudent(
        id: m['student_id'] as String,
        rollNo: m['roll_no'] as int?,
        name: m['full_name'] as String,
        admissionNo: m['admission_no'] as String,
      );
    }).toList();
  }

  /// Saves one sheet. Everyone not listed as absent is saved as present.
  /// The server checks the teacher, the lecture, the day and the location.
  /// Without a location, the server records it as not provided.
  static Future<SaveResult> save(
    String lectureId,
    List<String> absentIds, {
    LocationReading? location,
  }) async {
    final r = await _client.rpc('save_attendance', params: {
      'p_lecture_id': lectureId,
      'p_absent_student_ids': absentIds,
      if (location != null) ...{
        'p_latitude': location.latitude,
        'p_longitude': location.longitude,
        'p_accuracy_m': location.accuracyM,
        'p_is_mocked': location.isMocked,
        'p_read_at': location.readAt.toUtc().toIso8601String(),
      },
    }) as Map<String, dynamic>;

    return SaveResult(
      reviewStatus: r['review_status'] as String,
      locationResult: r['location_result'] as String,
      present: r['present'] as int,
      absent: r['absent'] as int,
    );
  }
}
