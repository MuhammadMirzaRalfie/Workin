import 'dart:math' as math;

import 'package:flutter/services.dart';

import '../models/exercise.dart';
import '../models/training_plan.dart';
import 'plan_builder.dart';
import 'stats.dart';

/// Satu acara latihan yang siap diekspor ke kalender HP (`.ics` / Android Intent).
class CalendarExportEvent {
  const CalendarExportEvent({
    required this.uid,
    required this.start,
    required this.end,
    required this.summary,
    required this.description,
  });

  final String uid;
  final DateTime start;
  final DateTime end;
  final String summary;
  final String description;

  Duration get duration => end.difference(start);
}

/// Escape teks sesuai RFC 5545 bagian 3.3.11 (TEXT).
String escapeIcsText(String value) {
  return value
      .replaceAll(r'\', r'\\')
      .replaceAll('\r\n', r'\n')
      .replaceAll('\r', r'\n')
      .replaceAll('\n', r'\n')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,');
}

String _pad2(int n) => n.toString().padLeft(2, '0');
String _pad4(int n) => n.toString().padLeft(4, '0');

/// Format waktu lokal floating RFC 5545: `YYYYMMDDTHHMMSS`.
String formatIcsLocalDateTime(DateTime d) {
  return '${_pad4(d.year)}${_pad2(d.month)}${_pad2(d.day)}'
      'T${_pad2(d.hour)}${_pad2(d.minute)}${_pad2(d.second)}';
}

/// Format waktu UTC RFC 5545 untuk DTSTAMP: `YYYYMMDDTHHMMSSZ`.
String formatIcsUtcDateTime(DateTime d) {
  final utc = d.toUtc();
  return '${_pad4(utc.year)}${_pad2(utc.month)}${_pad2(utc.day)}'
      'T${_pad2(utc.hour)}${_pad2(utc.minute)}${_pad2(utc.second)}Z';
}

/// Membangun satu [CalendarExportEvent] untuk sesi latihan terjadwal.
CalendarExportEvent buildSingleSessionEvent({
  required WorkoutProgram program,
  required DateTime date,
  int hour = 17,
  int minute = 0,
  int? weekNumber,
}) {
  final day = startOfDay(date);
  final start = DateTime(day.year, day.month, day.day, hour, minute);
  final minutes = math.max(1, program.totalMinutes);
  final end = start.add(Duration(minutes: minutes));
  final safeProgramId = program.id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
  final uid = 'workin-${planDateKey(day)}-$safeProgramId@workin.local';

  final headerParts = [
    if (weekNumber != null && weekNumber > 0) 'Minggu $weekNumber dari 4',
    program.focus.label,
    '$minutes mnt',
    if (!program.isCustom) program.level.label,
  ];
  final description =
      program.description.trim().isEmpty
          ? headerParts.join(' · ')
          : '${headerParts.join(' · ')}\n${program.description.trim()}';

  return CalendarExportEvent(
    uid: uid,
    start: start,
    end: end,
    summary: 'Workin: ${program.name}',
    description: description,
  );
}

/// Membangun daftar [CalendarExportEvent] untuk seluruh jadwal aktif 4 minggu.
///
/// Tanggal yang sengaja dilewati di `plan.skippedDates` tidak dimasukkan.
List<CalendarExportEvent> buildPlanExportEvents({
  required TrainingPlan plan,
  int hour = 17,
  int minute = 0,
}) {
  final weeks = buildPlanWeeks(plan);
  final events = <CalendarExportEvent>[];

  for (final week in weeks) {
    final indices = List<int>.generate(week.programs.length, (i) => i)
      ..sort((a, b) => week.dates[a].compareTo(week.dates[b]));
    for (final i in indices) {
      final date = week.dates[i];
      if (plan.isDateSkipped(date)) continue;
      final program = week.programs[i];
      events.add(
        buildSingleSessionEvent(
          program: program,
          date: date,
          hour: hour,
          minute: minute,
          weekNumber: week.number,
        ),
      );
    }
  }
  return events;
}

/// Menghasilkan konten file `.ics` yang valid sesuai RFC 5545 (CRLF `\r\n`).
String generateIcs(
  List<CalendarExportEvent> events, {
  DateTime? generatedAt,
}) {
  final stamp = formatIcsUtcDateTime(generatedAt ?? DateTime.now());
  final lines = <String>[
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Workin//Home Workout//ID',
    'CALSCALE:GREGORIAN',
    'METHOD:PUBLISH',
  ];

  for (final event in events) {
    lines.addAll([
      'BEGIN:VEVENT',
      'UID:${escapeIcsText(event.uid)}',
      'DTSTAMP:$stamp',
      'DTSTART:${formatIcsLocalDateTime(event.start)}',
      'DTEND:${formatIcsLocalDateTime(event.end)}',
      'SUMMARY:${escapeIcsText(event.summary)}',
      'DESCRIPTION:${escapeIcsText(event.description)}',
      'END:VEVENT',
    ]);
  }

  lines.add('END:VCALENDAR');
  return '${lines.join('\r\n')}\r\n';
}

/// Helper cepat untuk membuat `.ics` 1 sesi terjadwal.
String generateSingleSessionIcs({
  required WorkoutProgram program,
  required DateTime date,
  int hour = 17,
  int minute = 0,
  int? weekNumber,
  DateTime? generatedAt,
}) {
  final event = buildSingleSessionEvent(
    program: program,
    date: date,
    hour: hour,
    minute: minute,
    weekNumber: weekNumber,
  );
  return generateIcs([event], generatedAt: generatedAt);
}

/// Helper cepat untuk membuat `.ics` jadwal aktif 4 minggu.
String generatePlanIcs({
  required TrainingPlan plan,
  int hour = 17,
  int minute = 0,
  DateTime? generatedAt,
}) {
  final events = buildPlanExportEvents(plan: plan, hour: hour, minute: minute);
  return generateIcs(events, generatedAt: generatedAt);
}

/// Antarmuka ekspor kalender ke OS (dipisah agar mudah diuji tanpa Android).
abstract class CalendarExporter {
  /// Buka aplikasi kalender bawaan HP untuk menambahkan 1 acara.
  /// Mengembalikan `true` jika berhasil membuka intent kalender.
  Future<bool> insertToDeviceCalendar(CalendarExportEvent event);

  /// Bagikan konten `.ics` lewat intent `ACTION_SEND` native.
  /// Mengembalikan `true` jika dialog berbagi berhasil dibuka.
  Future<bool> shareIcsContent({
    required String icsContent,
    required String fileName,
    required String subject,
  });
}

/// Implementasi Android ringan berbasis [MethodChannel] (tanpa plugin pihak ke-3).
class MethodChannelCalendarExporter implements CalendarExporter {
  const MethodChannelCalendarExporter();

  static const channelName = 'com.homeworkout.home_workout/calendar';
  static const _channel = MethodChannel(channelName);

  @override
  Future<bool> insertToDeviceCalendar(CalendarExportEvent event) async {
    try {
      final result = await _channel.invokeMethod<bool>('insertEvent', {
        'title': event.summary,
        'description': event.description,
        'startMillis': event.start.millisecondsSinceEpoch,
        'endMillis': event.end.millisecondsSinceEpoch,
      });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> shareIcsContent({
    required String icsContent,
    required String fileName,
    required String subject,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('shareIcs', {
        'icsContent': icsContent,
        'fileName': fileName,
        'subject': subject,
      });
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
