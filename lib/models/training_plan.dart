import 'exercise.dart';

/// Gaya pembagian jadwal mingguan (split) pada rencana latihan 4 minggu.
enum SplitStyle {
  fullBody(
    'Full Body',
    'Latih seluruh tubuh di tiap sesi; cocok untuk 2–3 hari per minggu.',
  ),
  upperLower(
    'Upper / Lower',
    'Bergantian tubuh atas dan bawah agar otot pulih bergiliran.',
  ),
  pushPullLegs(
    'Push / Pull / Legs',
    'Pola dorong, tarik, dan kaki untuk volume kekuatan seimbang.',
  ),
  hybrid(
    'Hybrid (Kekuatan + HIIT/Core)',
    'Kombinasi latihan kekuatan, inti, dan HIIT/kardio dalam seminggu.',
  ),
  custom(
    'Custom Split',
    'Atur sendiri kategori fokus untuk setiap hari latihan pilihanmu.',
  );

  const SplitStyle(this.label, this.description);

  final String label;
  final String description;
}

/// Kunci tanggal lokal berformat `yyyy-MM-dd` untuk pencatatan jadwal.
String planDateKey(DateTime date) {
  final y = date.year.toString().padLeft(4, '0');
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Hari latihan bawaan (1 = Senin … 7 = Minggu) berdasarkan jumlah sesi.
List<int> defaultTrainingDaysFor(int sessionsPerWeek) =>
    switch (sessionsPerWeek.clamp(
      TrainingPlan.minTrainingDays,
      TrainingPlan.maxTrainingDays,
    )) {
      2 => const [DateTime.tuesday, DateTime.friday],
      3 => const [DateTime.monday, DateTime.wednesday, DateTime.friday],
      4 => const [
        DateTime.monday,
        DateTime.tuesday,
        DateTime.thursday,
        DateTime.friday,
      ],
      5 => const [
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
      ],
      _ => const [
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
        DateTime.saturday,
      ],
    };

/// Menormalkan daftar hari latihan menjadi unik, terurut `1..7`, dan valid.
List<int> normalizeTrainingDays(
  Iterable<int>? days, {
  int fallbackCount = 4,
}) {
  final valid =
      {
        if (days != null)
          for (final d in days)
            if (d >= DateTime.monday && d <= DateTime.sunday) d,
      }.toList()..sort();
  if (valid.length >= TrainingPlan.minTrainingDays &&
      valid.length <= TrainingPlan.maxTrainingDays) {
    return valid;
  }
  return List<int>.from(defaultTrainingDaysFor(fallbackCount));
}

/// Rencana latihan bertahap 4 minggu dengan split & jadwal mingguan fleksibel.
class TrainingPlan {
  TrainingPlan({
    required DateTime startedOn,
    required this.level,
    int? sessionsPerWeek,
    this.splitStyle = SplitStyle.hybrid,
    List<int>? trainingDays,
    Map<int, BodyFocus> customDayFocus = const {},
    this.offerRestDayMobility = true,
    List<String> skippedDates = const [],
  }) : startedOn = DateTime(startedOn.year, startedOn.month, startedOn.day),
       trainingDays = List.unmodifiable(
         normalizeTrainingDays(
           trainingDays,
           fallbackCount: sessionsPerWeek ?? 4,
         ),
       ),
       customDayFocus = Map.unmodifiable({
         for (final entry in customDayFocus.entries)
           if (entry.key >= DateTime.monday && entry.key <= DateTime.sunday)
             entry.key: entry.value,
       }),
       skippedDates = List.unmodifiable(
         {
           for (final d in skippedDates)
             if (d.trim().isNotEmpty) d.trim(),
         }.toList()..sort(),
       );

  static const weeks = 4;
  static const minTrainingDays = 2;
  static const maxTrainingDays = 6;

  /// Tanggal (tanpa jam) hari pertama minggu 1.
  final DateTime startedOn;
  final Level level;
  final SplitStyle splitStyle;

  /// Hari latihan dalam seminggu (`1..7` = Sen..Min), terurut unik.
  final List<int> trainingDays;

  /// Pemetaan hari (`1..7`) → fokus kategori untuk [SplitStyle.custom].
  final Map<int, BodyFocus> customDayFocus;

  /// Tawarkan sesi opsional [BodyFocus.mobility] pada hari istirahat.
  final bool offerRestDayMobility;

  /// Tanggal sesi terlewat (`yyyy-MM-dd`) yang sengaja dilewati pengguna.
  final List<String> skippedDates;

  int get sessionsPerWeek => trainingDays.length;

  bool isTrainingWeekday(int weekday) => trainingDays.contains(weekday);

  bool isDateSkipped(DateTime date) => skippedDates.contains(planDateKey(date));

  TrainingPlan copyWith({
    DateTime? startedOn,
    Level? level,
    SplitStyle? splitStyle,
    List<int>? trainingDays,
    Map<int, BodyFocus>? customDayFocus,
    bool? offerRestDayMobility,
    List<String>? skippedDates,
  }) {
    return TrainingPlan(
      startedOn: startedOn ?? this.startedOn,
      level: level ?? this.level,
      splitStyle: splitStyle ?? this.splitStyle,
      trainingDays: trainingDays ?? this.trainingDays,
      customDayFocus: customDayFocus ?? this.customDayFocus,
      offerRestDayMobility: offerRestDayMobility ?? this.offerRestDayMobility,
      skippedDates: skippedDates ?? this.skippedDates,
    );
  }

  TrainingPlan withSkippedDate(DateTime date) {
    final key = planDateKey(date);
    if (skippedDates.contains(key)) return this;
    return copyWith(skippedDates: [...skippedDates, key]);
  }

  Map<String, dynamic> toJson() => {
    'startedOn': startedOn.toIso8601String(),
    'level': level.name,
    'sessionsPerWeek': sessionsPerWeek,
    'splitStyle': splitStyle.name,
    'trainingDays': trainingDays,
    'customDayFocus': {
      for (final entry in customDayFocus.entries)
        entry.key.toString(): entry.value.name,
    },
    'offerRestDayMobility': offerRestDayMobility,
    'skippedDates': skippedDates,
  };

  factory TrainingPlan.fromJson(Map<String, dynamic> json) {
    final sessionsPerWeek = (json['sessionsPerWeek'] as num?)?.toInt() ?? 4;
    final rawDays = json['trainingDays'];
    final parsedDays =
        rawDays is List
            ? [
              for (final d in rawDays)
                if (d is num) d.toInt(),
            ]
            : null;
    final rawCustom = json['customDayFocus'];
    final parsedCustom = <int, BodyFocus>{};
    if (rawCustom is Map) {
      for (final entry in rawCustom.entries) {
        final weekday = int.tryParse(entry.key.toString());
        if (weekday != null &&
            weekday >= DateTime.monday &&
            weekday <= DateTime.sunday) {
          parsedCustom[weekday] = BodyFocus.fromLegacyName(
            entry.value?.toString(),
          );
        }
      }
    }
    final rawSkipped = json['skippedDates'];
    final parsedSkipped =
        rawSkipped is List
            ? [
              for (final d in rawSkipped)
                if (d is String && d.isNotEmpty) d,
            ]
            : const <String>[];

    return TrainingPlan(
      startedOn: DateTime.parse(json['startedOn'] as String),
      level: Level.values.asNameMap()[json['level']] ?? Level.pemula,
      sessionsPerWeek: sessionsPerWeek,
      splitStyle:
          SplitStyle.values.asNameMap()[json['splitStyle']] ??
          SplitStyle.hybrid,
      trainingDays: parsedDays,
      customDayFocus: parsedCustom,
      offerRestDayMobility: json['offerRestDayMobility'] as bool? ?? true,
      skippedDates: parsedSkipped,
    );
  }
}
