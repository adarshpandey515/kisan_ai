import 'package:flutter/material.dart';

import '../services/market_data_service.dart';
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
  MarketPreferences _preferences = MarketPreferences.defaults();
  bool _loading = true;
  bool _saving = false;
  bool _loadingCommodities = false;
  String? _error;
  String? _commodityError;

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
      final selectedState = states.contains(saved.state)
          ? saved.state
          : (states.isEmpty ? saved.state : states.first);
      final districts = await MarketDataService.fetchDistricts(selectedState);
      final selectedDistrict = districts.contains(saved.district)
          ? saved.district
          : (districts.isEmpty ? saved.district : districts.first);
      final preferences = saved.copyWith(
        state: selectedState,
        district: selectedDistrict,
      );
      final records = await MarketDataService.fetchPrices(preferences);
      final selectedCommodities = preferences.selectedCommodities.isEmpty
          ? kDefaultCommodityWatchlist
          : preferences.selectedCommodities;
      final normalized = preferences.copyWith(
        selectedCommodities: selectedCommodities,
      );
      final watchlistRecords = MarketDataService.filterByCommodities(
        records,
        normalized.selectedCommodities,
      );

      await MarketDataService.savePreferences(normalized);

      if (!mounted) {
        return;
      }

      setState(() {
        _states = states;
        _districts = districts;
        _records = records;
        _watchlistRecords = watchlistRecords;
        _preferences = normalized;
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

      if (!mounted) {
        return;
      }

      setState(() {
        _records = records;
        _watchlistRecords = watchlistRecords;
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
    });
    await _refreshRecords();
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
      final nextDistrict = districts.contains(_preferences.district)
          ? _preferences.district
          : (districts.isEmpty ? '' : districts.first);
      final next = _preferences.copyWith(
        state: value,
        district: nextDistrict,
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
              title: const Text('Choose commodities'),
              content: SizedBox(
                width: double.maxFinite,
                height: 420,
                child: Column(
                  children: [
                    TextField(
                      controller: searchController,
                      decoration: const InputDecoration(
                        hintText: 'Search commodity',
                        prefixIcon: Icon(Icons.search_rounded),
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
                          ? const Center(child: Text('No commodities found.'))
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
                  child: const Text('Cancel'),
                ),
                TextButton(
                  onPressed: () {
                    selected
                      ..clear()
                      ..addAll(kDefaultCommodityWatchlist);
                    Navigator.of(context).pop(selected.toList()..sort());
                  },
                  child: const Text('Reset Default'),
                ),
                FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pop(selected.toList()..sort()),
                  child: const Text('Save'),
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
            const SectionHeader(
              title: 'Market Prices',
              subtitle:
                  'Saved mandi watchlist with retry-safe live prices from Palghar by default.',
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
                dateLabel:
                    MarketDataService.formatArrivalDate(_preferences.date),
              ),
            ),
            const SizedBox(height: 18),
            DelayedReveal(
              delay: const Duration(milliseconds: 120),
              child: _Panel(
                title: 'Regular commodity watchlist',
                subtitle:
                    'Pick any number of commodities. Home shows the first 5 with live prices.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed:
                              _loadingCommodities ? null : _fetchCommodityCatalog,
                          icon: _loadingCommodities
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.download_rounded),
                          label: Text(
                            _commodityCatalog.isEmpty
                                ? 'Fetch commodities'
                                : 'Refresh commodities',
                          ),
                        ),
                        OutlinedButton.icon(
                          onPressed: _commodityCatalog.isEmpty || _loadingCommodities
                              ? null
                              : _openCommodityDialog,
                          icon: const Icon(Icons.tune_rounded),
                          label: const Text('Choose commodities'),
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
                          ? 'The commodity list loads only when you tap the fetch button.'
                          : '${_commodityCatalog.length} commodities loaded.',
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
                              onDeleted: () {
                                final next = [..._preferences.selectedCommodities]
                                  ..remove(commodity);
                                _saveAndRefresh(
                                  _preferences.copyWith(
                                    selectedCommodities: next.isEmpty
                                        ? kDefaultCommodityWatchlist
                                        : next,
                                  ),
                                );
                              },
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
                title: 'Watchlist prices',
                subtitle:
                    '${_preferences.state} · ${_preferences.district} · ${MarketDataService.formatArrivalDate(_preferences.date)}',
                child: _error != null
                    ? _ErrorState(message: _error!, onRetry: _loadMarketData)
                    : _loading
                        ? const Center(child: CircularProgressIndicator())
                        : topWatchlist.isEmpty
                            ? const Text(
                                'No watchlist price records found for the selected date.',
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
                title: 'Fetched results',
                subtitle:
                    'The app retries after failure and resets the connection before trying again.',
                child: _error != null
                    ? _ErrorState(message: _error!, onRetry: _loadMarketData)
                    : _loading
                        ? const Center(child: CircularProgressIndicator())
                        : _records.isEmpty
                            ? const Text('No market data available.')
                            : Column(
                                children: (_watchlistRecords.isEmpty
                                        ? _records
                                        : _watchlistRecords)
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
    required this.dateLabel,
  });

  final List<String> stateItems;
  final List<String> districtItems;
  final MarketPreferences preferences;
  final bool loading;
  final ValueChanged<String?> onStateChanged;
  final ValueChanged<String?> onDistrictChanged;
  final VoidCallback onPickDate;
  final String dateLabel;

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
            'Search mandi prices',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Default state and district are Maharashtra and Palghar, and your last choice is saved.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: scheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue:
                stateItems.contains(preferences.state) ? preferences.state : null,
            decoration: const InputDecoration(labelText: 'State'),
            items: stateItems
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: loading ? null : onStateChanged,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: districtItems.contains(preferences.district)
                ? preferences.district
                : null,
            decoration: const InputDecoration(labelText: 'District'),
            items: districtItems
                .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                .toList(),
            onChanged: loading ? null : onDistrictChanged,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: loading ? null : onPickDate,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text('Date: $dateLabel'),
          ),
        ],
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
          Text(
            '₹${record.modalPrice.toStringAsFixed(0)}',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: scheme.primary,
            ),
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
