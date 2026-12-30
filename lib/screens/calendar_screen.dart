import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';

import '../l10n/strings.dart';
import '../models/personal_event.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';
import '../widgets/prayer_strip.dart';
import '../widgets/ui.dart';

class CalendarScreen extends StatefulWidget {
  /// Replaced in tests to show the screen on a chosen day.
  final DateTime Function() clock;
  const CalendarScreen({super.key, this.clock = DateTime.now});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final PrayerService _prayer = PrayerService();
  final StorageService _storage = StorageService();

  static final DateTime _firstMonth = DateTime(2020);
  static final DateTime _lastMonth = DateTime(2035, 12);

  late DateTime _selected = _dayOf(widget.clock());
  late DateTime _month = DateTime(_selected.year, _selected.month);
  late final List<PersonalEvent> _events = _storage.getEvents();

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  List<PersonalEvent> _eventsFor(DateTime day) =>
      _events.where((e) => _dayOf(e.date) == _dayOf(day)).toList();

  void _changeMonth(int by) {
    final month = DateTime(_month.year, _month.month + by);
    if (month.isBefore(_firstMonth) || month.isAfter(_lastMonth)) return;
    setState(() => _month = month);
  }

  /// The one or two Hijri months that this month falls in.
  String _hijriMonths() {
    final first = HijriCalendar.fromDate(_month);
    final last =
        HijriCalendar.fromDate(DateTime(_month.year, _month.month + 1, 0));
    final end = '${hijriMonthName(last.hMonth)} ${last.hYear}';
    if (first.hMonth == last.hMonth) return end;
    final start = hijriMonthName(first.hMonth);
    return first.hYear == last.hYear
        ? '$start – $end'
        : '$start ${first.hYear} – $end';
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hijri = HijriCalendar.fromDate(_selected);
    final dayEvents = _eventsFor(_selected);

    return Scaffold(
      body: Column(
        children: [
          TopBlock(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Row(
              children: [
                IconTile(
                    icon: AppIcons.back,
                    label: tr('previous_month'),
                    onTop: true,
                    onTap: () => _changeMonth(-1)),
                Expanded(
                  child: Column(
                    children: [
                      ScreenTitle('${gregMonthName(_month.month)} ${_month.year}',
                          size: 26, align: TextAlign.center),
                      Text(_hijriMonths(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 15,
                              height: 1.4,
                              color: Palette.onTopMuted)),
                    ],
                  ),
                ),
                IconTile(
                    icon: AppIcons.forward,
                    label: tr('next_month'),
                    onTop: true,
                    onTap: () => _changeMonth(1)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
              children: [
                GestureDetector(
                  onHorizontalDragEnd: (d) {
                    final speed = d.primaryVelocity ?? 0;
                    if (speed.abs() < 250) return;
                    final rtl = Directionality.of(context) == TextDirection.rtl;
                    // A page turns towards the side it is pulled from.
                    _changeMonth((speed < 0) == rtl ? -1 : 1);
                  },
                  child: AppCard(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    child: _monthGrid(p),
                  ),
                ),
                _SectionTitle(
                  tr('prayer_times'),
                  note:
                      '${weekdayName(_selected.weekday)} ${hijri.hDay} ${hijriMonthName(hijri.hMonth)}',
                ),
                PrayerStrip(prayers: _prayer.prayersForDate(_selected)),
                _SectionTitle(tr('events')),
                AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  child: dayEvents.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Text(tr('no_events'),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 16, color: p.muted)),
                        )
                      : Column(
                          children: [
                            for (int i = 0; i < dayEvents.length; i++)
                              SettingRow(
                                leading: StarIcon(size: 24, fill: p.amber),
                                title: dayEvents[i].title,
                                subtitle: (dayEvents[i].note ?? '').isEmpty
                                    ? null
                                    : dayEvents[i].note,
                                bold: true,
                                divider: i > 0,
                                trailing: IconTile(
                                  icon: AppIcons.bin,
                                  label: tr('delete_event'),
                                  onTap: () => _deleteEvent(dayEvents[i]),
                                ),
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 14),
                PillButton(
                  text: tr('add_event'),
                  icon: AppIcons.plus,
                  filled: true,
                  onTap: _addEventDialog,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _monthGrid(Palette p) {
    final names = weekdayShortNames();
    final offset = _month.weekday % 7; // 0 = Sunday
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final weeks = (offset + days + 6) ~/ 7;
    final today = _dayOf(widget.clock());

    return Column(
      children: [
        Row(
          children: [
            for (int i = 0; i < 7; i++)
              Expanded(
                child: SizedBox(
                  height: 28,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(names[i],
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            // Friday and Saturday are the weekend.
                            color: i >= 5 ? p.brand : p.muted)),
                  ),
                ),
              ),
          ],
        ),
        for (int week = 0; week < weeks; week++)
          Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(child: _dayCell(p, week * 7 + i - offset + 1, days, today)),
            ],
          ),
      ],
    );
  }

  Widget _dayCell(Palette p, int number, int daysInMonth, DateTime today) {
    if (number < 1 || number > daysInMonth) return const SizedBox(height: 50);
    final day = DateTime(_month.year, _month.month, number);
    final isSelected = day == _selected;
    final isToday = day == today;
    final hijriDay = HijriCalendar.fromDate(day).hDay;

    return Semantics(
      button: true,
      selected: isSelected,
      child: InkResponse(
        radius: 26,
        onTap: () => setState(() => _selected = day),
        child: SizedBox(
          height: 50,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (isSelected || isToday)
                StarIcon(
                  size: 49,
                  fill: isSelected ? p.selectedDay : p.soft,
                ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$number',
                        style: TextStyle(
                            fontSize: 17,
                            height: 1.15,
                            fontWeight: isSelected || isToday
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: isSelected ? p.onSelectedDay : p.text)),
                    Text('$hijriDay',
                        style: TextStyle(
                            fontSize: 12,
                            height: 1.15,
                            color: isSelected ? p.onSelectedDay : p.muted)),
                  ],
                ),
              ),
              if (_eventsFor(day).isNotEmpty)
                PositionedDirectional(
                  top: 1,
                  end: 5,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.amber,
                      border: Border.all(color: p.card, width: 1),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addEventDialog() async {
    final event = await showDialog<PersonalEvent>(
      context: context,
      builder: (_) => _EventDialog(day: _selected),
    );
    if (event == null || !mounted) return;
    setState(() => _events.add(event));
    await _storage.saveEvents(_events);
  }

  void _deleteEvent(PersonalEvent e) {
    setState(() => _events.removeWhere((x) => x.id == e.id));
    _storage.saveEvents(_events);
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;
  final String? note;
  const _SectionTitle(this.text, {this.note});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(text,
                  style: TextStyle(
                      fontSize: 18,
                      height: 1.3,
                      fontWeight: FontWeight.w800,
                      color: p.text)),
            ),
          ),
          if (note != null)
            Flexible(
              child: Text(note!,
                  textAlign: TextAlign.end,
                  style: TextStyle(fontSize: 15, height: 1.3, color: p.muted)),
            ),
        ],
      ),
    );
  }
}

class _EventDialog extends StatefulWidget {
  final DateTime day;
  const _EventDialog({required this.day});

  @override
  State<_EventDialog> createState() => _EventDialogState();
}

class _EventDialogState extends State<_EventDialog> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  void _save() {
    if (_title.text.trim().isEmpty) return;
    Navigator.pop(
      context,
      PersonalEvent(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        date: widget.day,
        title: _title.text.trim(),
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr('add_event')),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              autofocus: true,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(labelText: tr('title_label')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              onSubmitted: (_) => _save(),
              decoration: InputDecoration(labelText: tr('note_optional')),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(tr('cancel'))),
          FilledButton(onPressed: _save, child: Text(tr('save'))),
        ],
      );
}
