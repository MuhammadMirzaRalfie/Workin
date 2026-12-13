import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_workout/data/workout_library.dart';
import 'package:home_workout/main.dart';
import 'package:home_workout/models/exercise.dart';
import 'package:home_workout/models/training_plan.dart';
import 'package:home_workout/models/workout_session.dart';
import 'package:home_workout/screens/calendar_screen.dart';
import 'package:home_workout/screens/home_shell.dart';
import 'package:home_workout/services/calendar_export.dart';
import 'package:home_workout/services/reminders.dart';
import 'package:home_workout/state/app_state.dart';
import 'package:home_workout/theme.dart';
import 'package:home_workout/widgets/settings_sections.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'widget_test.dart' show usePhoneScreen;

class _SpyReminderScheduler implements ReminderScheduler {
  ReminderSettings? lastSettings;
  List<ScheduledReminder> lastPlan = const [];
  final cancelledDates = <DateTime>[];
  int applyCount = 0;

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> apply(
    ReminderSettings settings, {
    List<ScheduledReminder> plan = const [],
  }) async {
    applyCount++;
    lastSettings = settings;
    lastPlan = plan;
  }

  @override
  Future<void> cancelForDate(DateTime date) async {
    cancelledDates.add(date);
  }
}

class _FakeCalendarExporter implements CalendarExporter {
  _FakeCalendarExporter({
    this.insertResult = false,
    this.shareResult = false,
  });

  final bool insertResult;
  final bool shareResult;
  final insertedEvents = <CalendarExportEvent>[];
  final sharedIcs = <String>[];

  @override
  Future<bool> insertToDeviceCalendar(CalendarExportEvent event) async {
    insertedEvents.add(event);
    return insertResult;
  }

  @override
  Future<bool> shareIcsContent({
    required String icsContent,
    required String fileName,
    required String subject,
  }) async {
    sharedIcs.add(icsContent);
    return shareResult;
  }
}

WorkoutSession _makeSession({
  required String id,
  required DateTime at,
  String programId = 'push_pemula',
  String programName = 'Dorong Pemula',
  BodyFocus focus = BodyFocus.push,
  int durationSeconds = 900,
  double calories = 78,
  int exercisesDone = 8,
  List<ExerciseRecord> records = const [],
}) => WorkoutSession(
  id: id,
  programId: programId,
  programName: programName,
  startedAt: at,
  durationSeconds: durationSeconds,
  calories: calories,
  exercisesDone: exercisesDone,
  focus: focus,
  records: records,
);

Future<AppState> _makeState(
  Map<String, Object> prefs, {
  required DateTime now,
  ReminderScheduler reminders = const NoopReminderScheduler(),
}) async {
  SharedPreferences.setMockInitialValues({'weightKg': 68.0, ...prefs});
  return AppState(
    await SharedPreferences.getInstance(),
    clock: () => now,
    reminders: reminders,
  );
}

void main() {
  group('calendar_export.dart (RFC 5545 .ics)', () {
    test('generatePlanIcs menghasilkan VCALENDAR valid dan jumlah VEVENT tepat untuk 4 minggu', () {
      // 5 Okt 2026 = Senin.
      final plan = TrainingPlan(
        startedOn: DateTime(2026, 10, 5),
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5], // 3 sesi × 4 minggu = 12 sesi
      );

      final events = buildPlanExportEvents(plan: plan, hour: 17, minute: 30);
      expect(events, hasLength(12));

      final ics = generatePlanIcs(
        plan: plan,
        hour: 17,
        minute: 30,
        generatedAt: DateTime.utc(2026, 10, 1, 10, 0, 0),
      );

      // Wajib memakai CRLF (\r\n) sesuai RFC 5545.
      expect(ics, endsWith('\r\n'));
      expect(ics.replaceAll('\r\n', '').contains('\n'), isFalse);

      expect(ics, contains('BEGIN:VCALENDAR\r\n'));
      expect(ics, contains('VERSION:2.0\r\n'));
      expect(ics, contains('PRODID:-//Workin//Home Workout//ID\r\n'));
      expect(ics, contains('END:VCALENDAR\r\n'));

      final veventCount = 'BEGIN:VEVENT'.allMatches(ics).length;
      final endEventCount = 'END:VEVENT'.allMatches(ics).length;
      expect(veventCount, 12);
      expect(endEventCount, 12);
      expect(ics, contains('DTSTAMP:20261001T100000Z\r\n'));
      expect(ics, contains('DTSTART:20261005T173000\r\n'));

      // Tanggal dilewati tidak masuk ke daftar VEVENT.
      final withSkip = plan.withSkippedDate(DateTime(2026, 10, 5));
      expect(buildPlanExportEvents(plan: withSkip), hasLength(11));
    });

    test('durasi DTEND akurat sesuai totalMinutes program & escaping karakter khusus valid', () {
      final program = programById('push_pemula')!;
      final event = buildSingleSessionEvent(
        program: program,
        date: DateTime(2026, 12, 13),
        hour: 18,
        minute: 15,
        weekNumber: 1,
      );
      expect(event.duration.inMinutes, program.totalMinutes);
      expect(event.start, DateTime(2026, 12, 13, 18, 15));
      expect(
        event.end,
        DateTime(2026, 12, 13, 18, 15).add(Duration(minutes: program.totalMinutes)),
      );

      // Uji escaping RFC 5545 untuk backslash, koma, titik koma, dan newline.
      final specialEvent = CalendarExportEvent(
        uid: 'workin-special@workin.local',
        start: DateTime(2026, 12, 13, 7, 0),
        end: DateTime(2026, 12, 13, 7, 20),
        summary: r'Dorong, Tarik; Kaki \ Inti',
        description: 'Baris 1, fokus; dada\nBaris 2',
      );
      final ics = generateIcs(
        [specialEvent],
        generatedAt: DateTime.utc(2026, 12, 13, 0, 0, 0),
      );
      expect(
        ics,
        contains(r'SUMMARY:Dorong\, Tarik\; Kaki \\ Inti' '\r\n'),
      );
      expect(
        ics,
        contains(r'DESCRIPTION:Baris 1\, fokus\; dada\nBaris 2' '\r\n'),
      );
      expect(ics, contains('DTSTART:20261213T070000\r\n'));
      expect(ics, contains('DTEND:20261213T072000\r\n'));
    });
  });

  group('reminders.dart: Notifikasi Pintar, Smart Skip & Streak', () {
    test('ID deterministik per tanggal & kompatibilitas JSON ReminderSettings lama', () {
      final date = DateTime(2026, 12, 13);
      expect(workoutNotificationId(date), 20261213);
      expect(streakNotificationId(date), 30261213);

      // JSON lama tanpa field streak tetap terbaca dengan nilai default aman.
      final legacy = ReminderSettings.fromJson({
        'enabled': true,
        'hour': 17,
        'minute': 30,
        'weekdays': [1, 3, 5],
      });
      expect(legacy.enabled, isTrue);
      expect(legacy.hour, 17);
      expect(legacy.minute, 30);
      expect(legacy.weekdays, {1, 3, 5});
      expect(legacy.streakReminderEnabled, isFalse);
      expect(legacy.streakHour, 20);
      expect(legacy.streakMinute, 0);

      // Round-trip JSON v3 dengan pengingat streak.
      final updated = legacy.copyWith(
        streakReminderEnabled: true,
        streakHour: 21,
        streakMinute: 15,
      );
      final roundTrip = ReminderSettings.fromJson(updated.toJson());
      expect(roundTrip.streakReminderEnabled, isTrue);
      expect(roundTrip.streakHour, 21);
      expect(roundTrip.streakMinute, 15);
    });

    test('buildSmartReminderPlan menghasilkan notifikasi kontekstual 7–14 hari dengan TrainingPlan aktif', () {
      // Senin 5 Okt 2026 pukul 08:00.
      final now = DateTime(2026, 10, 5, 8, 0);
      final plan = TrainingPlan(
        startedOn: DateTime(2026, 10, 5),
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5], // Sen (Dorong), Rab (Tarik), Jum (Bawah)
        offerRestDayMobility: false,
      );
      const settings = ReminderSettings(
        enabled: true,
        hour: 17,
        minute: 0,
        weekdays: {1, 3, 5},
        streakReminderEnabled: false,
      );

      final items = buildSmartReminderPlan(
        settings: settings,
        now: now,
        level: Level.pemula,
        plan: plan,
        horizonDays: 14,
      );

      // 14 hari = 2 minggu × 3 hari latihan = 6 notifikasi latihan.
      expect(items, hasLength(6));
      expect(items.every((r) => r.kind == ReminderKind.workout), isTrue);

      // Hari 1: Dorong Pemula dengan nama & durasi.
      final pushBase = programById('push_pemula')!;
      expect(items[0].id, 20261005);
      expect(items[0].programId, 'push_pemula');
      expect(
        items[0].title,
        'Waktunya ${pushBase.name} (${pushBase.totalMinutes} mnt)',
      );
      expect(items[0].body, contains('Minggu 1'));

      // Minggu 2 (Senin 12 Okt) memakai varian progresi @m2.
      expect(items[3].id, 20261012);
      expect(items[3].programId, 'push_pemula@m2');
      expect(items[3].body, contains('Minggu 2'));
    });

    test('tanpa rencana aktif memakai program rotasi harian sesuai hari terpilih', () {
      final now = DateTime(2026, 10, 5, 8, 0); // Senin
      const settings = ReminderSettings(
        enabled: true,
        hour: 18,
        minute: 0,
        weekdays: {DateTime.monday, DateTime.thursday},
      );

      final items = buildSmartReminderPlan(
        settings: settings,
        now: now,
        level: Level.menengah,
        plan: null,
        horizonDays: 10,
      );

      // Rentang 5..14 Okt mencakup Sen 5, Kam 8, Sen 12 -> 3 notifikasi.
      expect(items, hasLength(3));
      expect(items.first.id, 20261005);
      expect(items.first.title, startsWith('Waktunya '));
      expect(items.first.title, contains('mnt)'));
      expect(items.first.body, contains('Menengah'));
    });

    test('Smart Skip membatalkan tanggal yang sudah selesai & toggle streak hanya untuk hari jadwal belum selesai', () {
      final now = DateTime(2026, 10, 5, 8, 0); // Senin
      final plan = TrainingPlan(
        startedOn: DateTime(2026, 10, 5),
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
        offerRestDayMobility: true,
      );
      const settings = ReminderSettings(
        enabled: true,
        hour: 17,
        minute: 0,
        weekdays: {1, 2, 3, 5}, // Selasa adalah hari istirahat (mobilitas)
        streakReminderEnabled: true,
        streakHour: 20,
        streakMinute: 30,
      );

      // Senin 5 Okt sudah selesai latihan!
      final completedToday = [
        _makeSession(id: 'done-1', at: DateTime(2026, 10, 5, 7, 30)),
      ];

      final items = buildSmartReminderPlan(
        settings: settings,
        now: now,
        level: Level.pemula,
        plan: plan,
        sessions: completedToday,
        horizonDays: 7,
      );

      // Senin 5 Okt harus dilewati penuh (tidak ada workout maupun streak).
      expect(items.where((r) => r.id == 20261005), isEmpty);
      expect(items.where((r) => r.id == 30261005), isEmpty);

      // Selasa 6 Okt (hari istirahat + mobilitas): boleh ada ajakan pemulihan,
      // tetapi TIDAK boleh ada notifikasi streak.
      final tueWorkout = items.where((r) => r.id == 20261006).toList();
      expect(tueWorkout, hasLength(1));
      expect(tueWorkout.single.title, startsWith('Pemulihan:'));
      expect(items.where((r) => r.id == 30261006), isEmpty);

      // Rabu 7 Okt & Jumat 9 Okt (hari jadwal belum selesai): ada workout + streak.
      final wedStreak = items.where((r) => r.id == 30261007).toList();
      expect(wedStreak, hasLength(1));
      expect(wedStreak.single.kind, ReminderKind.streak);
      expect(wedStreak.single.scheduledAt, DateTime(2026, 10, 7, 20, 30));

      final friStreak = items.where((r) => r.id == 30261009).toList();
      expect(friStreak, hasLength(1));
    });

    test('AppState.addSession hari ini otomatis memanggil cancelForDate(today) & perubahan rencana menjadwalkan ulang', () async {
      final spy = _SpyReminderScheduler();
      final today = DateTime(2026, 10, 5, 9, 0);
      final state = await _makeState({}, now: today, reminders: spy);

      await state.setReminder(
        state.reminder.copyWith(
          enabled: true,
          hour: 17,
          streakReminderEnabled: true,
        ),
      );
      final appliesAfterEnable = spy.applyCount;
      expect(spy.lastPlan, isNotEmpty);

      // Mulai rencana 4 minggu -> menjadwalkan ulang notifikasi kontekstual.
      await state.startPlan(
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5],
      );
      expect(spy.applyCount, greaterThan(appliesAfterEnable));
      expect(
        spy.lastPlan.any((r) => r.programId == 'push_pemula'),
        isTrue,
      );

      // Sesi hari kemarin tidak membatalkan notifikasi hari ini.
      await state.addSession(
        _makeSession(id: 'yesterday', at: DateTime(2026, 10, 4, 18, 0)),
      );
      expect(spy.cancelledDates, isEmpty);

      // Sesi hari ini -> Smart Skip otomatis memanggil cancelForDate(today).
      await state.addSession(
        _makeSession(id: 'today', at: DateTime(2026, 10, 5, 10, 0)),
      );
      expect(spy.cancelledDates, [DateTime(2026, 10, 5)]);
    });
  });

  group('Widget test: HomeShell (4 tab), CalendarScreen & ReminderSetting', () {
    testWidgets('HomeShell menampilkan 4 tab (Beranda, Latihan, Kalender, Progres) dan bisa berpindah mulus', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final state = await _makeState({}, now: DateTime(2026, 12, 13, 9, 0));

      await tester.pumpWidget(HomeWorkoutApp(state: state));
      await tester.pumpAndSettle();

      final dock = tester.widget<WorkinBottomDock>(
        find.byType(WorkinBottomDock),
      );
      expect(dock.destinations, hasLength(4));
      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Latihan'), findsOneWidget);
      expect(find.text('Kalender'), findsOneWidget);
      expect(find.text('Progres'), findsOneWidget);

      // Pindah ke tab Kalender.
      await tester.tap(find.text('Kalender'));
      await tester.pumpAndSettle();
      expect(find.text('Desember 2026'), findsOneWidget);
      expect(find.text('Hari ini'), findsWidgets);

      // Pindah ke tab Progres.
      await tester.tap(find.text('Progres'));
      await tester.pumpAndSettle();
      expect(find.text('Minggu ini'), findsOneWidget);
    });

    testWidgets('CalendarScreen: navigasi bulan, ketuk tanggal selesai & jadwal mendatang, serta ekspor .ics', (
      tester,
    ) async {
      usePhoneScreen(tester);
      // Rabu 7 Okt 2026.
      final now = DateTime(2026, 10, 7, 9, 0);
      final state = await _makeState({}, now: now);
      await state.startPlan(
        level: Level.pemula,
        splitStyle: SplitStyle.pushPullLegs,
        trainingDays: const [1, 3, 5], // Sen 5, Rab 7, Jum 9
      );

      // Sesi selesai di Senin 5 Okt dengan 1 rekor PR baru.
      await state.addSession(
        _makeSession(
          id: 's-mon',
          at: DateTime(2026, 10, 5, 7, 30),
          programId: 'push_pemula',
          programName: 'Dorong Pemula',
          focus: BodyFocus.push,
          durationSeconds: 1080,
          calories: 95,
          exercisesDone: 8,
          records: const [
            ExerciseRecord(
              exerciseId: 'knee_push_up',
              exerciseName: 'Push-up Lutut',
              actualReps: 12,
              isReps: true,
            ),
          ],
        ),
      );

      final fakeExporter = _FakeCalendarExporter(
        insertResult: false,
        shareResult: true,
      );
      String? copiedClipboard;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedClipboard = (call.arguments as Map)['text'] as String?;
            }
            return null;
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.light),
            home: CalendarScreen(exporter: fakeExporter),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Header bulan & target sentuh tombol navigasi bulan >= 48dp.
      expect(find.text('Oktober 2026'), findsOneWidget);
      final prevBtn = find.byTooltip('Bulan sebelumnya');
      final nextBtn = find.byTooltip('Bulan berikutnya');
      expect(tester.getSize(prevBtn).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(prevBtn).height, greaterThanOrEqualTo(48));
      expect(tester.getSize(nextBtn).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(nextBtn).height, greaterThanOrEqualTo(48));

      // Hari ini (Rabu 7 Okt) adalah hari jadwal Tarik Pemula.
      expect(find.text('Rabu, 7 Okt'), findsOneWidget);
      expect(find.text('Tarik Pemula'), findsOneWidget);
      expect(find.text('Mulai latihan'), findsOneWidget);
      expect(find.bySubtype<FilledButton>(), findsOneWidget);

      // Ketuk Senin 5 Okt -> tampil detail sesi selesai + PR baru.
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Senin, 5 Okt,')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Senin, 5 Okt'), findsOneWidget);
      expect(find.text('Sesi selesai'), findsOneWidget);
      expect(find.text('Dorong Pemula'), findsOneWidget);
      expect(find.textContaining('95 kkal'), findsOneWidget);
      expect(find.textContaining('1 PR baru'), findsOneWidget);

      // Ketuk Jumat 9 Okt (jadwal mendatang) -> tampil Tubuh Bawah Pemula & tombol ekspor.
      await tester.tap(
        find.bySemanticsLabel(RegExp('^Jumat, 9 Okt,')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Jumat, 9 Okt'), findsOneWidget);
      expect(find.text('Tubuh Bawah Pemula'), findsOneWidget);
      expect(find.text('Mulai latihan'), findsOneWidget);

      // Ketuk "Ekspor ke kalender" -> memanggil intent lalu fallback ke sheet .ics.
      await tester.scrollUntilVisible(
        find.text('Ekspor ke kalender'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ekspor ke kalender'));
      await tester.pumpAndSettle();
      expect(fakeExporter.insertedEvents, hasLength(1));
      expect(find.text('Salin teks .ics'), findsOneWidget);

      await tester.tap(find.text('Salin teks .ics'));
      await tester.pumpAndSettle();
      expect(copiedClipboard, contains('BEGIN:VCALENDAR'));
      expect(copiedClipboard, contains('Workin: Tubuh Bawah Pemula'));

      // Ketuk "Ekspor jadwal" di AppBar -> ekspor jadwal 4 minggu via shareIcsContent.
      await tester.tap(find.text('Ekspor jadwal'));
      await tester.pumpAndSettle();
      expect(find.text('Ekspor jadwal 4 minggu'), findsOneWidget);
      await tester.tap(find.text('Bagikan jadwal .ics'));
      await tester.pumpAndSettle();
      expect(fakeExporter.sharedIcs, hasLength(1));
      expect('BEGIN:VEVENT'.allMatches(fakeExporter.sharedIcs.single).length, 12);

      // Navigasi ke bulan berikutnya (November 2026), lalu kembali lewat "Hari ini".
      await tester.scrollUntilVisible(
        nextBtn,
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text('November 2026'), findsOneWidget);

      await tester.tap(find.widgetWithText(TextButton, 'Hari ini'));
      await tester.pumpAndSettle();
      expect(find.text('Oktober 2026'), findsOneWidget);
      expect(find.text('Rabu, 7 Okt'), findsOneWidget);
    });

    testWidgets('CalendarScreen tampil bersih di mode gelap & ReminderSetting mendukung toggle streak', (
      tester,
    ) async {
      usePhoneScreen(tester);
      final spy = _SpyReminderScheduler();
      final state = await _makeState(
        {},
        now: DateTime(2026, 10, 5, 8, 0),
        reminders: spy,
      );

      // Cek CalendarScreen di mode gelap tanpa overflow.
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.dark),
            home: const CalendarScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Oktober 2026'), findsOneWidget);

      // Cek UI ReminderSetting toggle pengingat latihan + jaga streak.
      await tester.pumpWidget(
        AppScope(
          state: state,
          child: MaterialApp(
            theme: buildAppTheme(Brightness.dark),
            home: const Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(20),
                child: ReminderSetting(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Pengingat latihan'));
      await tester.pumpAndSettle();
      expect(find.text('Pengingat jaga streak'), findsOneWidget);

      await tester.tap(find.text('Pengingat jaga streak'));
      await tester.pumpAndSettle();
      expect(state.reminder.streakReminderEnabled, isTrue);
      expect(find.text('20.00'), findsOneWidget);
      expect(
        spy.lastPlan.any((r) => r.kind == ReminderKind.streak),
        isTrue,
      );
    });
  });
}
