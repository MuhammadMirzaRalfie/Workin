import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/workout_library.dart';
import '../models/custom_workout.dart';
import '../models/exercise.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../utils/format.dart';
import '../widgets/exercise_figure.dart';
import '../widgets/workin_ui.dart';

void openCustomWorkoutEditor(BuildContext context, [CustomWorkout? existing]) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => CustomWorkoutScreen(existing: existing)),
  );
}

/// Menyusun latihan sendiri dari katalog gerakan.
class CustomWorkoutScreen extends StatefulWidget {
  const CustomWorkoutScreen({super.key, this.existing});

  final CustomWorkout? existing;

  @override
  State<CustomWorkoutScreen> createState() => _CustomWorkoutScreenState();
}

class _CustomWorkoutScreenState extends State<CustomWorkoutScreen> {
  static const _restOptions = [0, 10, 15, 20, 30, 45, 60];
  static const _maxRounds = 5;

  late final TextEditingController _name;
  late List<CustomItem> _items;

  /// Kunci stabil per baris untuk daftar yang bisa digeser urutannya
  /// (gerakan yang sama boleh muncul dua kali).
  late List<int> _keys;
  int _nextKey = 0;
  late int _rounds;
  late int _rest;
  late bool _withWarmUp;

  @override
  void initState() {
    super.initState();
    final w = widget.existing;
    _name = TextEditingController(text: w?.name ?? '');
    _items = [...?w?.items];
    _keys = [for (final _ in _items) _nextKey++];
    _rounds = w?.rounds ?? 2;
    _rest = w?.restSeconds ?? 30;
    _withWarmUp = w?.withWarmUp ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  CustomWorkout _draft() => CustomWorkout(
    id: widget.existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
    name: _name.text.trim().isEmpty ? 'Latihanku' : _name.text.trim(),
    items: _items,
    rounds: _rounds,
    restSeconds: _rest,
    withWarmUp: _withWarmUp,
  );

  Future<void> _addExercise() async {
    final picked = await showModalBottomSheet<List<Exercise>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _ExercisePicker(),
    );
    if (picked == null || picked.isEmpty) return;
    setState(() {
      final added = <CustomItem>[];
      final addedKeys = <int>[];
      for (final exercise in picked) {
        final step = defaultStepFor(exercise);
        added.add(
          CustomItem(
            exerciseId: exercise.id,
            amount: step.isReps ? step.reps! : step.seconds,
            isReps: step.isReps,
            perSide: step.perSide,
          ),
        );
        addedKeys.add(_nextKey++);
      }
      _items = [..._items, ...added];
      _keys = [..._keys, ...addedKeys];
    });
  }

  void _update(int index, CustomItem item) {
    setState(() => _items = [..._items]..[index] = item);
  }

  void _remove(int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _items = [..._items]..removeAt(index);
      _keys = [..._keys]..removeAt(index);
    });
  }

  void _reorder(int from, int to) {
    HapticFeedback.selectionClick();
    if (to > from) to--;
    setState(() {
      _items = [..._items];
      _keys = [..._keys];
      _items.insert(to, _items.removeAt(from));
      _keys.insert(to, _keys.removeAt(from));
    });
  }

  Future<void> _save() async {
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal satu gerakan')),
      );
      return;
    }
    HapticFeedback.lightImpact();
    await AppScope.read(context).saveCustomWorkout(_draft());
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final weight = AppScope.of(context).weightKg ?? 60;
    final program = programFromCustom(_draft());

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.existing == null ? 'Buat latihan' : 'Ubah latihan'),
      ),
      body: ReorderableListView.builder(
        buildDefaultDragHandles: false,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        onReorder: _reorder,
        header: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nama latihan',
                hintText: 'contoh: Pagi singkat',
              ),
            ),
            const SizedBox(height: 24),
            WorkinSectionHeader(
              title: 'Gerakan',
              subtitle:
                  _items.isEmpty
                      ? 'Belum ada gerakan. Tambahkan dari katalog di bawah.'
                      : 'Seret ikon garis di kiri untuk mengatur urutan.',
              trailing:
                  _items.isNotEmpty
                      ? Text(
                        '${_items.length} item',
                        style: textTheme.bodySmall,
                      )
                      : null,
            ),
            const SizedBox(height: 10),
          ],
        ),
        itemCount: _items.length,
        itemBuilder:
            (context, i) => _ItemRow(
              key: ValueKey(_keys[i]),
              index: i,
              item: _items[i],
              onChanged: (item) => _update(i, item),
              onRemove: () => _remove(i),
            ),
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _addExercise,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tambah gerakan'),
            ),
            const SizedBox(height: 24),
            const WorkinSectionHeader(title: 'Pengaturan sesi'),
            const SizedBox(height: 12),
            WorkinCard(
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Putaran',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Jumlah pengulangan seluruh gerakan',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        _Stepper(
                          value: '$_rounds×',
                          onMinus:
                              _rounds > 1
                                  ? () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _rounds--);
                                  }
                                  : null,
                          onPlus:
                              _rounds < _maxRounds
                                  ? () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _rounds++);
                                  }
                                  : null,
                          label: 'putaran',
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Istirahat antar gerakan',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final r in _restOptions)
                              ChoiceChip(
                                label: Text(r == 0 ? 'Tanpa' : '$r dtk'),
                                selected: _rest == r,
                                shape: const StadiumBorder(),
                                onSelected: (_) {
                                  HapticFeedback.selectionClick();
                                  setState(() => _rest = r);
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  InkWell(
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppRadius.md),
                    ),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _withWarmUp = !_withWarmUp);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Pemanasan & pendinginan',
                                  style: textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '1 menit di awal dan di akhir',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: p.tintaPudar,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Switch(
                            value: _withWarmUp,
                            onChanged: (v) {
                              HapticFeedback.selectionClick();
                              setState(() => _withWarmUp = v);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: WorkinActionBar(
        summaryText:
            _items.isEmpty
                ? 'Tambahkan minimal 1 gerakan untuk menyimpan'
                : '${_items.length} gerakan · ${program.totalMinutes} mnt · '
                    '±${formatNumber(program.estimateCalories(weight))} kkal',
        child: FilledButton(onPressed: _save, child: const Text('Simpan')),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    super.key,
    required this.index,
    required this.item,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final CustomItem item;
  final ValueChanged<CustomItem> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final exercise = exerciseById(item.exerciseId);
    final step = item.isReps ? 1 : 5;
    final min = item.isReps ? 1 : 5;
    final max = item.isReps ? 100 : 600;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: WorkinCard(
        padding: const EdgeInsets.fromLTRB(4, 8, 6, 10),
        child: Column(
          children: [
            Row(
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: Semantics(
                    label: 'Geser urutan ${exercise?.name ?? item.exerciseId}',
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 10,
                      ),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        size: 22,
                        color: p.tintaPudar,
                      ),
                    ),
                  ),
                ),
                if (exercise != null && ExerciseFigure.hasPose(exercise.id))
                  Container(
                    width: 50,
                    height: 40,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: p.permukaanTinggi.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ExerciseFigure(
                      exerciseId: exercise.id,
                      animate: false,
                    ),
                  ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    exercise?.name ?? item.exerciseId,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Hapus gerakan',
                  icon: Icon(
                    Icons.close_rounded,
                    size: 20,
                    color: p.tintaPudar,
                  ),
                  onPressed: onRemove,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 6),
              child: Row(
                children: [
                  _Stepper(
                    value: '${item.amount}',
                    label:
                        item.isReps
                            ? (item.perSide ? 'kali/sisi' : 'kali')
                            : 'detik',
                    onMinus:
                        item.amount - step >= min
                            ? () {
                              HapticFeedback.selectionClick();
                              onChanged(
                                item.copyWith(amount: item.amount - step),
                              );
                            }
                            : null,
                    onPlus:
                        item.amount + step <= max
                            ? () {
                              HapticFeedback.selectionClick();
                              onChanged(
                                item.copyWith(amount: item.amount + step),
                              );
                            }
                            : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 136),
                        child: WorkinPillSwitcher<bool>(
                          compact: true,
                          expand: true,
                          options: const [
                            WorkinPillOption(value: true, label: 'Reps'),
                            WorkinPillOption(value: false, label: 'Detik'),
                          ],
                          selected: item.isReps,
                          onSelected:
                              (isReps) => onChanged(
                                item.copyWith(
                                  isReps: isReps,
                                  amount: isReps ? 10 : 30,
                                ),
                              ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tombol − angka + yang ringkas.
class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.value,
    required this.label,
    required this.onMinus,
    required this.onPlus,
  });

  final String value;
  final String label;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Kurangi',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.remove_circle_outline_rounded),
          onPressed: onMinus,
        ),
        Semantics(
          label: '$value $label',
          child: ExcludeSemantics(
            child: SizedBox(
              width: 58,
              child: Column(
                children: [
                  Text(value, style: numeralStyle(23)),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Tambah',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.add_circle_outline_rounded),
          onPressed: onPlus,
        ),
      ],
    );
  }
}

class _ExercisePicker extends StatefulWidget {
  const _ExercisePicker();

  @override
  State<_ExercisePicker> createState() => _ExercisePickerState();
}

class _ExercisePickerState extends State<_ExercisePicker> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  String? _selectedCategory;
  final List<Exercise> _selected = [];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _isSelected(Exercise e) => _selected.any((x) => x.id == e.id);

  void _toggleSelect(Exercise e) {
    HapticFeedback.selectionClick();
    setState(() {
      final idx = _selected.indexWhere((x) => x.id == e.id);
      if (idx >= 0) {
        _selected.removeAt(idx);
      } else {
        _selected.add(e);
      }
    });
  }

  void _onRowTap(Exercise e) {
    // Ketuk cepat: bila belum memilih multi-select, langsung tambahkan 1 gerakan.
    if (_selected.isEmpty) {
      HapticFeedback.selectionClick();
      Navigator.of(context).pop(<Exercise>[e]);
      return;
    }
    _toggleSelect(e);
  }

  List<(String, List<Exercise>)> _filteredCategories() {
    final q = _query.trim().toLowerCase();
    final result = <(String, List<Exercise>)>[];
    for (final (category, exercises) in exerciseCategories) {
      if (_selectedCategory != null && _selectedCategory != category) {
        continue;
      }
      final matches =
          q.isEmpty
              ? exercises
              : exercises
                  .where(
                    (e) =>
                        e.name.toLowerCase().contains(q) ||
                        e.cue.toLowerCase().contains(q),
                  )
                  .toList();
      if (matches.isNotEmpty) {
        result.add((category, matches));
      }
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = context.palette;
    final filtered = _filteredCategories();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.55,
      builder:
          (context, controller) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Pilih gerakan',
                            style: textTheme.titleLarge,
                          ),
                        ),
                        if (_selected.isNotEmpty)
                          TextButton(
                            onPressed: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selected.clear());
                            },
                            child: const Text('Batal pilih'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _selected.isEmpty
                          ? 'Ketuk gerakan untuk tambah cepat, atau centang untuk pilih beberapa.'
                          : '${_selected.length} gerakan dipilih',
                      style: textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _search,
                      onChanged: (v) => setState(() => _query = v),
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Cari gerakan...',
                        prefixIcon: const Icon(Icons.search_rounded, size: 20),
                        suffixIcon:
                            _query.isNotEmpty
                                ? IconButton(
                                  tooltip: 'Hapus pencarian',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    _search.clear();
                                    setState(() => _query = '');
                                  },
                                )
                                : null,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: const Text('Semua'),
                      selected: _selectedCategory == null,
                      shape: const StadiumBorder(),
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedCategory = null);
                      },
                    ),
                    for (final (category, _) in exerciseCategories) ...[
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: Text(category),
                        selected: _selectedCategory == category,
                        shape: const StadiumBorder(),
                        onSelected: (_) {
                          HapticFeedback.selectionClick();
                          setState(() => _selectedCategory = category);
                        },
                      ),
                    ],
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child:
                    filtered.isEmpty
                        ? ListView(
                          controller: controller,
                          children: [
                            WorkinEmptyState(
                              icon: Icons.search_off_rounded,
                              title: 'Gerakan tidak ditemukan',
                              description:
                                  'Coba kata kunci lain atau tampilkan semua kategori.',
                              actionLabel: 'Reset pencarian',
                              onAction: () {
                                _search.clear();
                                setState(() {
                                  _query = '';
                                  _selectedCategory = null;
                                });
                              },
                            ),
                          ],
                        )
                        : ListView(
                          controller: controller,
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          children: [
                            for (final (category, exercises) in filtered) ...[
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 14,
                                  bottom: 8,
                                ),
                                child: Text(
                                  category.toUpperCase(),
                                  style: kickerStyle(
                                    context,
                                    color: p.matrasTeks,
                                  ),
                                ),
                              ),
                              for (final e in exercises)
                                _PickerExerciseRow(
                                  exercise: e,
                                  selected: _isSelected(e),
                                  onTap: () => _onRowTap(e),
                                  onLongPress: () => _toggleSelect(e),
                                  onToggleCheck: () => _toggleSelect(e),
                                ),
                            ],
                          ],
                        ),
              ),
              if (_selected.isNotEmpty)
                WorkinActionBar(
                  child: FilledButton(
                    onPressed: () {
                      HapticFeedback.lightImpact();
                      Navigator.of(context).pop(List<Exercise>.from(_selected));
                    },
                    child: Text('Tambahkan ${_selected.length} gerakan'),
                  ),
                ),
            ],
          ),
    );
  }
}

class _PickerExerciseRow extends StatelessWidget {
  const _PickerExerciseRow({
    required this.exercise,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onToggleCheck,
  });

  final Exercise exercise;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onToggleCheck;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final isLight = Theme.of(context).brightness == Brightness.light;
    final radius = BorderRadius.circular(12);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color:
            selected
                ? p.matras.withValues(alpha: isLight ? 0.08 : 0.16)
                : p.permukaan,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? p.matras : p.garis.withValues(alpha: 0.85),
            width: selected ? 1.4 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 44,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: p.permukaanTinggi.withValues(alpha: 0.75),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: ExerciseFigure(
                    exerciseId: exercise.id,
                    animate: false,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        exercise.cue,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Semantics(
                  button: true,
                  checked: selected,
                  label: 'Pilih ${exercise.name}',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: onToggleCheck,
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Center(
                        child: AnimatedContainer(
                          duration:
                              MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 160),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: selected ? p.matras : Colors.transparent,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: selected ? p.matras : p.garis,
                              width: 1.6,
                            ),
                          ),
                          child:
                              selected
                                  ? Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: p.onMatras,
                                  )
                                  : null,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
