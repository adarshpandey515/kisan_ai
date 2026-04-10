import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/market_data_service.dart';
import '../utils/home_animations.dart';
import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/section_header.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  List<String> _states = const [];
  List<String> _districts = const [];
  List<String> _commodityCatalog = const [];
  List<MarketPriceRecord> _records = const [];
  List<MarketPriceRecord> _watchlistRecords = const [];
  List<DateTime> _availableDates = const [];
  MarketPreferences _preferences = MarketPreferences.defaults();
  bool _commoditySelectionEnabled = false;
  bool _loading = true;
  bool _saving = false;
  bool _loadingCommodities = false;
  bool _hasFetchedRecords = false;
  String? _error;
  String? _commodityError;
  String? _availabilityNote;

  @override
  void initState() {
    super.initState();
    _loadMarketData();
  }

  Future<void> _loadMarketData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final saved = await MarketDataService.loadPreferences();
      final states = await MarketDataService.fetchStates();
      final selectedState = states.contains(saved.state) ? saved.state : '';
      final districts = await MarketDataService.fetchDistricts(selectedState);
      final selectedDistrict = districts.contains(saved.district)
          ? saved.district
          : '';
      final preferences = saved.copyWith(
        state: selectedState,
        district: selectedDistrict,
      );
      final selectedCommodities = preferences.selectedCommodities.isEmpty
          ? kDefaultCommodityWatchlist
          : preferences.selectedCommodities;
      final normalized = preferences.copyWith(
        selectedCommodities: selectedCommodities,
      );

      await MarketDataService.savePreferences(normalized);

      if (!mounted) {
        return;
      }

      setState(() {
        _states = states;
        _districts = districts;
        _records = const [];
        _watchlistRecords = const [];
        _preferences = normalized;
        _commoditySelectionEnabled = normalized.commoditiesCustomized;
        _availableDates = const [];
        _availabilityNote = null;
        _hasFetchedRecords = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _fetchCommodityCatalog() async {
    setState(() {
      _loadingCommodities = true;
      _commodityError = null;
    });

    try {
      final commodityCatalog = await MarketDataService.fetchCommodityCatalog();
      if (!mounted) {
        return;
      }
      setState(() {
        _commodityCatalog = commodityCatalog;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _commodityError = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loadingCommodities = false;
        });
      }
    }
  }

  Future<void> _refreshRecords() async {
    if (_preferences.state.isEmpty || _preferences.district.isEmpty) {
      setState(() {
        _loading = false;
        _error = AppLocalizations.of(context)!.selectStateAndDistrict;
        _hasFetchedRecords = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final records = await MarketDataService.fetchPrices(_preferences);
      final watchlistRecords = MarketDataService.filterByCommodities(
        records,
        _preferences.selectedCommodities,
      );
      final availability = records.isEmpty
          ? await MarketDataService.fetchAvailability(
              state: _preferences.state,
              district: _preferences.district,
            )
          : null;

      if (!mounted) {
        return;
      }

      setState(() {
        _records = records;
        _watchlistRecords = watchlistRecords;
        _availableDates = availability?.districtDates ?? const [];
        _hasFetchedRecords = true;
        _availabilityNote = availability == null
            ? null
            : availability.districtDates.isNotEmpty
                ? 'No records for ${MarketDataService.formatArrivalDate(_preferences.date)}. Latest dates for ${_preferences.district}: ${availability.districtDates.take(5).map(MarketDataService.formatArrivalDate).join(', ')}.'
                : availability.stateDates.isNotEmpty
                    ? 'No records found for ${_preferences.district} in this dataset. Latest dates seen in ${_preferences.state}: ${availability.stateDates.take(5).map(MarketDataService.formatArrivalDate).join(', ')}.'
                    : 'No records were returned for this state from the current dataset.';
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error = error.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  Future<void> _saveAndRefresh(MarketPreferences next) async {
    await MarketDataService.savePreferences(next);
    if (!mounted) {
      return;
    }
    setState(() {
      _preferences = next;
      _records = const [];
      _watchlistRecords = const [];
      _availableDates = const [];
      _availabilityNote = null;
      _error = null;
      _hasFetchedRecords = false;
    });
  }

  Future<void> _updateState(String? value) async {
    if (value == null || value == _preferences.state) {
      return;
    }
    setState(() {
      _saving = true;
    });
    try {
      final districts = await MarketDataService.fetchDistricts(value);
      final next = _preferences.copyWith(
        state: value,
        district: '',
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _districts = districts;
      });
      await _saveAndRefresh(next);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
        });
      }
    }
  }

  Future<void> _updateDistrict(String? value) async {
    if (value == null || value == _preferences.district) {
      return;
    }
    await _saveAndRefresh(_preferences.copyWith(district: value));
  }

  Future<void> _updateDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _preferences.date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null) {
      return;
    }
    await _saveAndRefresh(
      _preferences.copyWith(date: DateTime(picked.year, picked.month, picked.day)),
    );
  }

  Future<void> _openCommodityDialog() async {
    final l10n = AppLocalizations.of(context)!;
    if (_commodityCatalog.isEmpty) {
      await _fetchCommodityCatalog();
      if (_commodityCatalog.isEmpty) {
        return;
      }
    }
    if (!mounted) {
      return;
    }

    final selected = {..._preferences.selectedCommodities};
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) {
        final searchController = TextEditingController();
        var query = '';
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final filtered = _commodityCatalog
                .where(
                  (item) =>
                      query.isEmpty ||
                      item.toLowerCase().contains(query.toLowerCase()),
                )
                .toList();
            return AlertDialog(
              title: Text(l10n.chooseCommodities),
              content: SizedBox(
                width: double.maxFinite,
                height: 420,
                child: Column(
                  children: [
                    TextField(
                      controller: searchController,
                      decoration: InputDecoration(
                        hintText: l10n.searchCommodity,
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          query = value.trim();
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: filtered.isEmpty
                          ? Center(child: Text(l10n.noCommoditiesFound))
                          : ListView.builder(
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final commodity = filtered[index];
                                return CheckboxListTile(
                                  value: selected.contains(commodity),
                                  title: Text(commodity),
                                  controlAffinity:
                                      ListTileControlAffinity.leading,
                                  onChanged: (_) {
                                    setDialogState(() {
                                      if (selected.contains(commodity)) {
                                        selected.remove(commodity);
                                      } else {
                                        selected.add(commodity);
                                      }
                                    });
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ),
                TextButton(
                  onPressed: () {
                    selected
                      ..clear()
                      ..addAll(kDefaultCommodityWatchlist);
                    Navigator.of(context).pop(selected.toList()..sort());
                  },
                  child: Text(l10n.resetDefault),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(selected.toList()..sort()),
                  child: Text(l10n.save),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) {
      return;
    }

    await _saveAndRefresh(
      _preferences.copyWith(
        selectedCommodities:
            result.isEmpty ? kDefaultCommodityWatchlist : result,
        commoditiesCustomized: true,
      ),
    );
    
    setState(() {
      _commoditySelectionEnabled = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final topWatchlist = MarketDataService.selectTopCommodities(
      _watchlistRecords.isEmpty ? _records : _watchlistRecords,
      _preferences.selectedCommodities,
    );

    return AppBackground(
      child: RefreshIndicator(
        onRefresh: _refreshRecords,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            SectionHeader(
              title: AppLocalizations.of(context)!.marketPrices,
              subtitle:
                  '',
            ),
            const SizedBox(height: 20),
            DelayedReveal(
              child: _FilterCard(
                stateItems: _states,
                districtItems: _districts,
                preferences: _preferences,
                loading: _loading || _saving,
                onStateChanged: _updateState,
                onDistrictChanged: _updateDistrict,
                onPickDate: _updateDate,
                onFetch: _refreshRecords,
                dateLabel:
                    MarketDataService.formatArrivalDate(_preferences.date),
                l10n: l10n,
              ),
            ),
            const SizedBox(height: 18),
            DelayedReveal(
              delay: const Duration(milliseconds: 120),
              child: _Panel(
                title: l10n.regularCommodityWatchlist,
                subtitle: _commoditySelectionEnabled
                    ? l10n.customizingCommodities
                    : l10n.usingDefaultCommodities,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (!_commoditySelectionEnabled)
                          FilledButton.icon(
                            onPressed: _loadingCommodities
                                ? null
                                : () async {
                                    if (_commodityCatalog.isEmpty) {
                                      await _fetchCommodityCatalog();
                                    }
                                    if (mounted) {
                                      setState(() {
                                        _commoditySelectionEnabled = true;
                                      });
                                    }
                                  },
                            icon: const Icon(Icons.edit_rounded),
                            label: Text(l10n.customizeCommodities),
                          )
                        else
                          OutlinedButton.icon(
                            onPressed: _commodityCatalog.isEmpty || _loadingCommodities
                                ? null
                                : _openCommodityDialog,
                            icon: const Icon(Icons.tune_rounded),
                            label: Text(l10n.editSelection),
                          ),
                        if (_commoditySelectionEnabled)
                          OutlinedButton.icon(
                            onPressed: () async {
                              await _saveAndRefresh(
                                _preferences.copyWith(
                                  selectedCommodities: kDefaultCommodityWatchlist.take(3).toList(),
                                  commoditiesCustomized: false,
                                ),
                              );
                              setState(() {
                                _commoditySelectionEnabled = false;
                              });
                            },
                            icon: const Icon(Icons.redo_rounded),
                            label: Text(l10n.resetToDefault),
                          ),
                      ],
                    ),
                    if (_commodityError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _commodityError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      _commodityCatalog.isEmpty
                          ? l10n.commodityListLoadsOnFetch
                          : l10n.commoditiesLoaded(_commodityCatalog.length),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _preferences.selectedCommodities
                          .map(
                            (commodity) => Chip(
                              label: Text(commodity),
                              onDeleted: _commoditySelectionEnabled
                                  ? () {
                                      final next = [..._preferences.selectedCommodities]
                                        ..remove(commodity);
                                      _saveAndRefresh(
                                        _preferences.copyWith(
                                          selectedCommodities: next.isEmpty
                                              ? kDefaultCommodityWatchlist
                                              : next,
                                          commoditiesCustomized: true,
                                        ),
                                      );
                                    }
                                  : null,
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            DelayedReveal(
              delay: const Duration(milliseconds: 220),
              child: _Panel(
                title: l10n.watchlistPrices,
                subtitle:
                    '${_preferences.state} · ${_preferences.district} · ${MarketDataService.formatArrivalDate(_preferences.date)}',
                child: _error != null
                    ? _ErrorState(message: _error!, onRetry: _refreshRecords)
                    : _loading
                        ? Column(
                            children: List.generate(
                              3,
                              (index) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: ShimmerLoader(
                                  width: double.infinity,
                                  height: 80,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                            ),
                          )
                        : !_hasFetchedRecords
                            ? Text(l10n.noPricesFetchedYet)
                        : topWatchlist.isEmpty
                            ? _NoMarketData(
                                message: _availabilityNote ??
                                    l10n.noWatchlistRecords,
                                availableDates: _availableDates,
                                onUseLatest: _availableDates.isEmpty
                                    ? null
                                    : () async {
                                        await _saveAndRefresh(
                                          _preferences.copyWith(
                                            date: _availableDates.first,
                                          ),
                                        );
                                        await _refreshRecords();
                                      },
                              )
                            : Column(
                                children: topWatchlist
                                    .map(
                                      (record) => Padding(
                                        padding: const EdgeInsets.only(bottom: 12),
                                        child: _HighlightTile(record: record),
                                      ),
                                    )
                                    .toList(),
                              ),
              ),
            ),
            const SizedBox(height: 18),
            DelayedReveal(
              delay: const Duration(milliseconds: 320),
              child: _Panel(
                title: l10n.fetchedResults,
                subtitle:
                    l10n.allMarketRowsReturned,
                child: _error != null
                    ? _ErrorState(message: _error!, onRetry: _refreshRecords)
                    : _loading
                        ? const Center(child: CircularProgressIndicator())
                        : !_hasFetchedRecords
                            ? Text(l10n.fetchedMandiRows)
                        : _records.isEmpty
                            ? _NoMarketData(
                                message: _availabilityNote ??
                                    l10n.noMarketDataAvailable,
                                availableDates: _availableDates,
                                onUseLatest: _availableDates.isEmpty
                                    ? null
                                    : () async {
                                        await _saveAndRefresh(
                                          _preferences.copyWith(
                                            date: _availableDates.first,
                                          ),
                                        );
                                        await _refreshRecords();
                                      },
                              )
                            : Column(
                                children: _records
                                    .map(
                                      (record) => Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 12),
                                        child: _PriceTile(record: record),
                                      ),
                                    )
                                    .toList(),
                              ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterCard extends StatelessWidget {
  const _FilterCard({
    required this.stateItems,
    required this.districtItems,
    required this.preferences,
    required this.loading,
    required this.onStateChanged,
    required this.onDistrictChanged,
    required this.onPickDate,
    required this.onFetch,
    required this.dateLabel,
    required this.l10n,
  });

  final List<String> stateItems;
  final List<String> districtItems;
  final MarketPreferences preferences;
  final bool loading;
  final Future<void> Function(String value) onStateChanged;
  final Future<void> Function(String value) onDistrictChanged;
  final VoidCallback onPickDate;
  final VoidCallback onFetch;
  final String dateLabel;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selectedState = stateItems.contains(preferences.state)
        ? preferences.state
        : null;
    final selectedDistrict = districtItems.contains(preferences.district)
        ? preferences.district
        : null;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.searchMandiPrices,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.onlyStatesAndDistricts,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          _SelectorField(
            label: l10n.stateLabel,
            value: selectedState,
            hintText: " ",
            enabled: !loading && stateItems.isNotEmpty,
            onTap: () async {
              final selected = await _showOptionPicker(
                context: context,
                title: '',
                items: stateItems,
                selectedValue: selectedState,
              );
              if (selected != null) {
                await onStateChanged(selected);
              }
            },
          ),
          const SizedBox(height: 12),
          _SelectorField(
            label: l10n.districtLabel,
            value: selectedDistrict,
            hintText: " ",
            enabled:
                !loading && preferences.state.isNotEmpty && districtItems.isNotEmpty,
            onTap: () async {
              final selected = await _showOptionPicker(
                context: context,
                title: '',
                items: districtItems,
                selectedValue: selectedDistrict,
              );
              if (selected != null) {
                await onDistrictChanged(selected);
              }
            },
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: loading ? null : onPickDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text('Date: $dateLabel'),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed:
                loading || preferences.state.isEmpty || preferences.district.isEmpty
                    ? null
                    : onFetch,
            icon: const Icon(Icons.search_rounded),
            label: Text(l10n.fetchPrices),
          ),
        ],
      ),
    );
  }

  Future<String?> _showOptionPicker({
    required BuildContext context,
    required String title,
    required List<String> items,
    required String? selectedValue,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final bottomInset = MediaQuery.of(sheetContext).viewInsets.bottom;
        return SafeArea(
          child: FractionallySizedBox(
            heightFactor: 0.72,
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Text(
                      title,
                      style: Theme.of(sheetContext).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: items.length,
                      separatorBuilder: (context, index) =>
                          const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final isSelected = item == selectedValue;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 2,
                          ),
                          title: Text(item),
                          trailing: isSelected
                              ? Icon(
                                  Icons.check_circle_rounded,
                                  color:
                                      Theme.of(context).colorScheme.primary,
                                )
                              : null,
                          onTap: () => Navigator.of(context).pop(item),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SelectorField extends StatelessWidget {
  const _SelectorField({
    required this.label,
    required this.hintText,
    required this.enabled,
    required this.onTap,
    this.value,
  });

  final String label;
  final String hintText;
  final String? value;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final decoration = theme.inputDecorationTheme;
    final border = decoration.enabledBorder ??
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        );
    final fillColor = enabled
        ? (decoration.fillColor ?? Colors.white)
        : scheme.onSurface.withValues(alpha: 0.05);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: InputDecorator(
          isEmpty: value == null || value!.isEmpty,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: fillColor,
            enabled: enabled,
            border: border,
            enabledBorder: border,
            focusedBorder: decoration.focusedBorder,
            disabledBorder: border,
            suffixIcon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: enabled
                  ? scheme.onSurface.withValues(alpha: 0.7)
                  : scheme.onSurface.withValues(alpha: 0.35),
            ),
          ),
          child: Text(
            value?.isNotEmpty == true ? value! : hintText,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: value?.isNotEmpty == true
                  ? scheme.onSurface
                  : scheme.onSurface.withValues(alpha: enabled ? 0.6 : 0.4),
            ),
          ),
        ),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _HighlightTile extends StatelessWidget {
  const _HighlightTile({required this.record});

  final MarketPriceRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: scheme.primary.withValues(alpha: 0.2),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  record.commodity,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${record.market} · ${record.variety}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          AnimatedPriceTrend(
            price: record.modalPrice,
            previousPrice: record.minPrice < record.modalPrice ? record.minPrice : null,
          ),
        ],
      ),
    );
  }
}

class _PriceTile extends StatelessWidget {
  const _PriceTile({required this.record});

  final MarketPriceRecord record;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.commodity,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                record.arrivalDateLabel,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: scheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${record.market} market · ${record.variety} · ${record.grade}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _PricePill(label: 'Min', value: '₹${record.minPrice.toStringAsFixed(0)}'),
              _PricePill(
                label: 'Modal',
                value: '₹${record.modalPrice.toStringAsFixed(0)}',
              ),
              _PricePill(label: 'Max', value: '₹${record.maxPrice.toStringAsFixed(0)}'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PricePill extends StatelessWidget {
  const _PricePill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: TextStyle(color: scheme.error)),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Reset connection and retry'),
        ),
      ],
    );
  }
}

class _NoMarketData extends StatelessWidget {
  const _NoMarketData({
    required this.message,
    required this.availableDates,
    required this.onUseLatest,
  });

  final String message;
  final List<DateTime> availableDates;
  final VoidCallback? onUseLatest;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message),
        if (availableDates.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: availableDates
                .take(5)
                .map(
                  (date) => Chip(
                    label: Text(MarketDataService.formatArrivalDate(date)),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: onUseLatest,
            icon: const Icon(Icons.event_available_rounded),
            label: const Text('Use latest available date'),
          ),
        ],
      ],
    );
  }
}
