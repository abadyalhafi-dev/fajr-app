import 'package:flutter/material.dart';

import '../data/prayer_methods.dart';
import '../l10n/strings.dart';
import '../services/alarm_service.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';
import '../widgets/prayer_strip.dart';
import '../widgets/ui.dart';

/// Choosing how the prayer times are calculated. The times at the top change at
/// once, so they can be compared with the mosque's.
class MethodScreen extends StatefulWidget {
  /// Replaced in tests to show the screen on a chosen day.
  final DateTime Function() clock;
  const MethodScreen({super.key, this.clock = DateTime.now});

  @override
  State<MethodScreen> createState() => _MethodScreenState();
}

class _MethodScreenState extends State<MethodScreen> {
  final StorageService _storage = StorageService();
  final PrayerService _prayer = PrayerService();

  void _apply(Future<void> saving) {
    setState(() {});
    saving.then((_) => AlarmService().applySoon(), onError: (Object e) {
      if (mounted) {
        showMessage(context, '${tr('error_prefix')}$e', isError: true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final country = _storage.country;
    final automatic = methodById(methodIdForCountry(country.code));
    final chosen = _storage.chosenMethodId;

    return Scaffold(
      body: Column(
        children: [
          TopBlock(
            padding: const EdgeInsets.fromLTRB(16, 14, 24, 20),
            child: Row(
              children: [
                IconTile(
                    icon: AppIcons.back,
                    label: tr('go_back'),
                    onTop: true,
                    onTap: () => Navigator.maybePop(context)),
                const SizedBox(width: 10),
                Expanded(child: ScreenTitle(tr('calc_method'), size: 26)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                  16, 14, 16, 18 + MediaQuery.paddingOf(context).bottom),
              children: [
                PrayerStrip(prayers: _prayer.prayersForDate(widget.clock())),
                const SizedBox(height: 14),
                _asrCard(context),
                const SizedBox(height: 14),
                AppCard(
                  child: Column(
                    children: [
                      _row(
                        context,
                        title: trp('method_automatic',
                            {'country': country.label}),
                        subtitle:
                            '${automatic.name}\n${automatic.description}',
                        selected: chosen == null,
                        divider: false,
                        onTap: () => _apply(_storage.setChosenMethodId(null)),
                      ),
                      for (final method in kPrayerMethods)
                        _row(
                          context,
                          title: method.name,
                          subtitle: method.description,
                          selected: chosen == method.id,
                          divider: true,
                          onTap: () =>
                              _apply(_storage.setChosenMethodId(method.id)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _asrCard(BuildContext context) => AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CardTitle(tr('asr_time')),
            _row(
              context,
              title: tr('asr_standard'),
              subtitle: tr('asr_standard_note'),
              selected: !_storage.isHanafiAsr,
              divider: false,
              onTap: () => _apply(_storage.setHanafiAsr(false)),
            ),
            _row(
              context,
              title: tr('asr_hanafi'),
              subtitle: tr('asr_hanafi_note'),
              selected: _storage.isHanafiAsr,
              divider: true,
              onTap: () => _apply(_storage.setHanafiAsr(true)),
            ),
          ],
        ),
      );

  Widget _row(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool selected,
    required bool divider,
    required VoidCallback onTap,
  }) {
    final p = context.palette;
    return Semantics(
      selected: selected,
      button: true,
      child: SettingRow(
        leading: StarIcon(
            size: 20,
            fill: selected ? p.amber : null,
            stroke: selected ? null : p.line),
        title: title,
        subtitle: subtitle,
        bold: selected,
        divider: divider,
        trailing: selected
            ? AppIcon(AppIcons.check, size: 22, color: p.brand)
            : null,
        onTap: onTap,
      ),
    );
  }
}
