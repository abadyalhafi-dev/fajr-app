import 'package:flutter/material.dart';

import 'l10n/strings.dart';
import 'screens/alarm_settings_screen.dart';
import 'screens/calendar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/settings_screen.dart';
import 'theme/app_theme.dart';
import 'widgets/drawings.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    // Rebuild all tabs immediately when the language changes.
    appLang.addListener(_onLang);
  }

  void _onLang() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    appLang.removeListener(_onLang);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        // Not const: every tab must be built again after a change.
        // ignore: prefer_const_literals_to_create_immutables
        children: [
          // ignore: prefer_const_constructors
          HomeScreen(),
          // ignore: prefer_const_constructors
          CalendarScreen(),
          AlarmSettingsScreen(isOpen: _index == 2),
          // ignore: prefer_const_constructors
          SettingsScreen(),
        ],
      ),
      bottomNavigationBar: AppNavigationBar(
        index: _index,
        onTap: (i) => setState(() => _index = i),
      ),
    );
  }
}

class AppNavigationBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const AppNavigationBar({super.key, required this.index, required this.onTap});

  static const List<(AppIcons, String)> _items = [
    (AppIcons.home, 'nav_home'),
    (AppIcons.calendar, 'nav_calendar'),
    (AppIcons.alarm, 'nav_alarm'),
    (AppIcons.settings, 'nav_settings'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.card,
      child: Container(
        decoration:
            BoxDecoration(border: Border(top: BorderSide(color: p.edge))),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              for (int i = 0; i < _items.length; i++)
                Expanded(child: _item(p, i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(Palette p, int i) {
    final (icon, label) = _items[i];
    final selected = i == index;
    final color = selected ? p.brand : p.muted;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: () => onTap(i),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(icon, color: color),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(tr(label),
                    maxLines: 1,
                    style: TextStyle(
                        fontSize: 13,
                        height: 1.3,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                        color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
