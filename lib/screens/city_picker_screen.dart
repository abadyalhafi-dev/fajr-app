import 'package:flutter/material.dart';

import '../data/cities.dart';
import '../l10n/strings.dart';
import '../services/alarm_service.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';
import '../widgets/drawings.dart';
import '../widgets/ui.dart';

/// Manual city picker: choose a country from a dropdown, then a city from the
/// list below (with search). Saves the city's coordinates for offline prayer
/// calculation — no location permission needed.
class CityPickerScreen extends StatefulWidget {
  const CityPickerScreen({super.key});

  @override
  State<CityPickerScreen> createState() => _CityPickerScreenState();
}

class _CityPickerScreenState extends State<CityPickerScreen> {
  final StorageService _storage = StorageService();
  final AlarmService _alarm = AlarmService();
  final TextEditingController _searchCtrl = TextEditingController();

  late CountryEntry _country;
  String _query = '';

  @override
  void initState() {
    super.initState();
    // Default to the country whose city matches the saved name, else first.
    _country = kCountries.firstWhere(
      (c) => c.cities.any((city) => city.ar == _storage.cityName),
      orElse: () => kCountries.first,
    );
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CityEntry> get _visibleCities {
    if (_query.trim().isEmpty) return _country.cities;
    final q = _query.trim().toLowerCase();
    return _country.cities
        .where((c) =>
            c.ar.contains(_query.trim()) || c.en.toLowerCase().contains(q))
        .toList();
  }

  Future<void> _selectCity(CityEntry city) async {
    await _storage.saveLocation(city.lat, city.lng, city.ar);
    _alarm.applySoon();
    if (!mounted) return;
    showMessage(context, trp('city_selected', {'city': city.label}));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final cities = _visibleCities;
    final words = TextStyle(
        fontFamily: AppTheme.bodyFont(appLang.value),
        fontSize: 17,
        color: p.text);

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
                Expanded(child: ScreenTitle(tr('select_city'))),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: AppCard(
              child: Column(
                children: [
                  Semantics(
                    label: tr('country'),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<CountryEntry>(
                        value: _country,
                        isExpanded: true,
                        dropdownColor: p.card,
                        borderRadius: BorderRadius.circular(16),
                        icon: AppIcon(AppIcons.down, size: 20, color: p.line),
                        style: words,
                        items: [
                          for (final c in kCountries)
                            DropdownMenuItem(value: c, child: Text(c.label)),
                        ],
                        onChanged: (c) {
                          if (c == null) return;
                          setState(() {
                            _country = c;
                            _searchCtrl.clear();
                            _query = '';
                          });
                        },
                      ),
                    ),
                  ),
                  Divider(height: 1, color: p.edge),
                  Row(
                    children: [
                      AppIcon(AppIcons.search, size: 22, color: p.line),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: _searchCtrl,
                          style: words,
                          onChanged: (v) => setState(() => _query = v),
                          decoration: InputDecoration(
                            hintText: tr('search_city'),
                            hintStyle: words.copyWith(color: p.muted),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: cities.isEmpty
                ? Center(
                    child: Text(tr('no_results'),
                        style: TextStyle(fontSize: 17, color: p.muted)),
                  )
                : ListView(
                    padding: EdgeInsets.fromLTRB(16, 14, 16,
                        16 + MediaQuery.paddingOf(context).bottom),
                    children: [
                      AppCard(
                        child: Column(
                          children: [
                            for (int i = 0; i < cities.length; i++)
                              _cityRow(p, cities[i], i > 0),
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

  Widget _cityRow(Palette p, CityEntry city, bool divider) {
    final isCurrent = city.ar == _storage.cityName;
    return SettingRow(
      leading: StarIcon(
          size: 18,
          fill: isCurrent ? p.amber : null,
          stroke: isCurrent ? null : p.line),
      title: city.label,
      bold: isCurrent,
      divider: divider,
      trailing: isCurrent
          ? AppIcon(AppIcons.check, size: 22, color: p.brand)
          : null,
      onTap: () => _selectCity(city),
    );
  }
}
