import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme.dart';
import 'calendar_screen.dart';
import 'home_screen.dart';
import 'programs_screen.dart';
import 'progress_screen.dart';

/// Definisi satu tab pada [WorkinBottomDock].
class WorkinDockItem {
  const WorkinDockItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Navigasi bawah atletis khas Workin (pengganti Material 3 `NavigationBar`).
class WorkinBottomDock extends StatelessWidget {
  const WorkinBottomDock({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.destinations,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<WorkinDockItem> destinations;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 180);
    final textTheme = Theme.of(context).textTheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.permukaan,
        border: Border(top: BorderSide(color: p.garis, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 66,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _DockTab(
                    item: destinations[i],
                    selected: i == selectedIndex,
                    duration: duration,
                    textTheme: textTheme,
                    onTap: () {
                      if (i != selectedIndex) {
                        HapticFeedback.selectionClick();
                        onSelected(i);
                      }
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockTab extends StatelessWidget {
  const _DockTab({
    required this.item,
    required this.selected,
    required this.duration,
    required this.textTheme,
    required this.onTap,
  });

  final WorkinDockItem item;
  final bool selected;
  final Duration duration;
  final TextTheme textTheme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = selected ? p.matrasTeks : p.tintaPudar;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          splashColor: p.matrasTeks.withValues(alpha: 0.10),
          highlightColor: p.matrasTeks.withValues(alpha: 0.06),
          child: SizedBox.expand(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  width: selected ? 26 : 0,
                  height: 2.5,
                  decoration: BoxDecoration(
                    color: selected ? p.matrasTeks : Colors.transparent,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(AppRadius.pill),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                AnimatedContainer(
                  duration: duration,
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color:
                        selected
                            ? p.matrasTeks.withValues(alpha: 0.12)
                            : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Icon(
                    selected ? item.selectedIcon : item.icon,
                    size: 22,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 3),
                ExcludeSemantics(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.labelSmall?.copyWith(
                      fontSize: 11.5,
                      height: 1.15,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                      color: fg,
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

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin {
  static const _destinations = [
    WorkinDockItem(
      label: 'Beranda',
      icon: Icons.home_outlined,
      selectedIcon: Icons.home_rounded,
    ),
    WorkinDockItem(
      label: 'Latihan',
      icon: Icons.fitness_center_outlined,
      selectedIcon: Icons.fitness_center_rounded,
    ),
    WorkinDockItem(
      label: 'Kalender',
      icon: Icons.calendar_month_outlined,
      selectedIcon: Icons.calendar_month_rounded,
    ),
    WorkinDockItem(
      label: 'Progres',
      icon: Icons.insights_outlined,
      selectedIcon: Icons.insights_rounded,
    ),
  ];

  int _index = 0;
  late final AnimationController _fadeController;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
      value: 1.0,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  void _selectTab(int next) {
    if (next == _index) return;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    setState(() => _index = next);
    if (reduceMotion) {
      _fadeController.value = 1.0;
    } else {
      _fadeController.forward(from: 0.35);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: IndexedStack(
          index: _index,
          children: [
            HomeScreen(onSeeAllPrograms: () => _selectTab(1)),
            const ProgramsScreen(),
            const CalendarScreen(),
            const ProgressScreen(),
          ],
        ),
      ),
      bottomNavigationBar: WorkinBottomDock(
        selectedIndex: _index,
        onSelected: _selectTab,
        destinations: _destinations,
      ),
    );
  }
}
