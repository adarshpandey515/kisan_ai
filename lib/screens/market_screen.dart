import 'dart:math';

import 'package:flutter/material.dart';

import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/section_header.dart';

class MarketScreen extends StatefulWidget {
  const MarketScreen({super.key});

  @override
  State<MarketScreen> createState() => _MarketScreenState();
}

class _MarketScreenState extends State<MarketScreen> {
  late final List<_MarketRate> _rates = _generateRates();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader(
              title: 'Market Prices',
              subtitle: 'Live crop rates with buyer and seller tools.',
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Buy & sell tools',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Post your produce, discover buyers, or shop for inputs.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: const [
                      _ToolAction(
                        icon: Icons.shopping_bag_outlined,
                        label: 'Buy inputs',
                      ),
                      _ToolAction(
                        icon: Icons.sell_outlined,
                        label: 'Sell produce',
                      ),
                      _ToolAction(
                        icon: Icons.local_shipping_outlined,
                        label: 'Book transport',
                      ),
                      _ToolAction(
                        icon: Icons.warehouse_outlined,
                        label: 'Find storage',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            DelayedReveal(
              delay: const Duration(milliseconds: 120),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Live market rates',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Updated every hour with multiple crop varieties.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Column(
                      children: _rates
                          .map(
                            (rate) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _MarketRateTile(rate: rate),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_MarketRate> _generateRates() {
    final rng = Random(DateTime.now().day + DateTime.now().month * 31);
    final markets = [
      'Nagpur',
      'Pune',
      'Delhi',
      'Kolkata',
      'Hyderabad',
      'Indore',
      'Lucknow',
      'Bengaluru',
    ];
    final crops = <_Crop>[
      _Crop(
        name: 'Tomato',
        unit: 'kg',
        varieties: ['Hybrid', 'Local', 'Cherry'],
        basePrice: 22,
      ),
      _Crop(
        name: 'Onion',
        unit: 'kg',
        varieties: ['Red', 'White', 'Nashik'],
        basePrice: 28,
      ),
      _Crop(
        name: 'Potato',
        unit: 'kg',
        varieties: ['Jyoti', 'Kufri', 'Atlantic'],
        basePrice: 18,
      ),
      _Crop(
        name: 'Wheat',
        unit: 'qtl',
        varieties: ['Sharbati', 'Lokwan', 'HD-2967'],
        basePrice: 2100,
      ),
      _Crop(
        name: 'Rice',
        unit: 'qtl',
        varieties: ['Basmati', 'Sona Masuri', 'IR-64'],
        basePrice: 2700,
      ),
      _Crop(
        name: 'Chilli',
        unit: 'kg',
        varieties: ['Teja', 'Byadgi', 'Guntur'],
        basePrice: 95,
      ),
      _Crop(
        name: 'Cotton',
        unit: 'qtl',
        varieties: ['Bunny', 'RCH-2', 'Mahyco'],
        basePrice: 7200,
      ),
    ];

    final rates = <_MarketRate>[];
    for (var i = 0; i < 12; i++) {
      final crop = crops[rng.nextInt(crops.length)];
      final variety = crop.varieties[rng.nextInt(crop.varieties.length)];
      final market = markets[rng.nextInt(markets.length)];
      final delta = rng.nextInt(7) - 3;
      final price =
          (crop.basePrice + (rng.nextDouble() * crop.basePrice * 0.2)) + delta;
      final change = (rng.nextDouble() * 6) * (rng.nextBool() ? 1 : -1);
      final updatedMinutes = 10 + rng.nextInt(90);
      rates.add(
        _MarketRate(
          crop: crop.name,
          variety: variety,
          market: market,
          unit: crop.unit,
          price: price,
          change: change,
          updatedMinutes: updatedMinutes,
        ),
      );
    }
    return rates;
  }
}

class _ToolAction extends StatelessWidget {
  const _ToolAction({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return OutlinedButton.icon(
      onPressed: () {},
      icon: Icon(icon, size: 18, color: scheme.primary),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        side: BorderSide(color: scheme.primary.withOpacity(0.3)),
        foregroundColor: scheme.onSurface,
      ),
    );
  }
}

class _MarketRateTile extends StatelessWidget {
  const _MarketRateTile({required this.rate});

  final _MarketRate rate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isUp = rate.change >= 0;
    final changeColor = isUp ? scheme.secondary : scheme.error;
    final sign = isUp ? '+' : '';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceVariant.withOpacity(0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: scheme.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(Icons.agriculture_outlined, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${rate.crop} · ${rate.variety}',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${rate.market} market · Updated ${rate.updatedMinutes} min ago',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '₹${rate.price.toStringAsFixed(0)}/${rate.unit}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$sign${rate.change.toStringAsFixed(1)}%',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: changeColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MarketRate {
  const _MarketRate({
    required this.crop,
    required this.variety,
    required this.market,
    required this.unit,
    required this.price,
    required this.change,
    required this.updatedMinutes,
  });

  final String crop;
  final String variety;
  final String market;
  final String unit;
  final double price;
  final double change;
  final int updatedMinutes;
}

class _Crop {
  const _Crop({
    required this.name,
    required this.unit,
    required this.varieties,
    required this.basePrice,
  });

  final String name;
  final String unit;
  final List<String> varieties;
  final double basePrice;
}
