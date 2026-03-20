import 'package:flutter/material.dart';

import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/section_header.dart';

class RentScreen extends StatefulWidget {
  const RentScreen({super.key});

  @override
  State<RentScreen> createState() => _RentScreenState();
}

class _RentScreenState extends State<RentScreen> {
  final List<_RentItem> _items = [
    _RentItem(
      title: 'Tractor - 45 HP',
      subtitle: 'Best for ploughing and transport',
      pricePerHour: 900,
      icon: Icons.agriculture_rounded,
      accent: Colors.green,
      location: 'Wardha • 6 km away',
      availability: 'Available today',
      owner: 'Ravi Agro Services',
      rating: 4.7,
      details: [
        'Fuel included for 3 hours',
        'Free operator included',
        'Minimum booking: 2 hours',
      ],
    ),
    _RentItem(
      title: 'Power Sprayer',
      subtitle: 'Uniform pesticide coverage',
      pricePerHour: 280,
      icon: Icons.water_drop_outlined,
      accent: Colors.teal,
      location: 'Sevagram • 3 km away',
      availability: 'Slots after 2 PM',
      owner: 'GreenField Tools',
      rating: 4.4,
      details: [
        '800L tank capacity',
        'Includes nozzles set',
        'Minimum booking: 1 hour',
      ],
    ),
    _RentItem(
      title: 'Combine Harvester',
      subtitle: 'Faster harvest with grain separator',
      pricePerHour: 1850,
      icon: Icons.grass_rounded,
      accent: Colors.deepOrange,
      location: 'Nagpur • 18 km away',
      availability: 'Book 24 hrs in advance',
      owner: 'Harvest Pro Rentals',
      rating: 4.6,
      details: [
        'Cereal & pulses compatible',
        'Includes operator',
        'Minimum booking: 4 hours',
      ],
    ),
    _RentItem(
      title: 'Mini Tiller',
      subtitle: 'Ideal for vegetable beds',
      pricePerHour: 450,
      icon: Icons.settings_outlined,
      accent: Colors.indigo,
      location: 'Hingna • 9 km away',
      availability: 'Available tomorrow',
      owner: 'Agri Helper Co.',
      rating: 4.2,
      details: [
        'Compact for tight rows',
        'Fuel not included',
        'Minimum booking: 2 hours',
      ],
    ),
  ];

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
              title: 'Rent Farm Equipment',
              subtitle: 'Browse trusted rentals and schedule quickly.',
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
                    'Create rent listing',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Add your equipment and start receiving booking requests.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurface.withOpacity(0.7),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _openCreateListing,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Create listing'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ..._items.asMap().entries.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DelayedReveal(
                      delay: Duration(milliseconds: 80 * entry.key),
                      child: _RentCard(
                        item: entry.value,
                        onView: () => _openDetails(entry.value),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _openCreateListing() async {
    final nameController = TextEditingController();
    final priceController = TextEditingController();
    final locationController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<_RentItem>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('New rent listing'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'Equipment name',
                  ),
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Enter equipment name'
                          : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: priceController,
                  decoration: const InputDecoration(labelText: 'Price per hour'),
                  keyboardType: TextInputType.number,
                  validator: (value) =>
                      value == null || value.trim().isEmpty
                          ? 'Enter price'
                          : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: locationController,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final price =
                    double.tryParse(priceController.text.trim()) ?? 0;
                Navigator.pop(
                  context,
                  _RentItem(
                    title: nameController.text.trim(),
                    subtitle: 'New listing',
                    pricePerHour: price,
                    icon: Icons.handyman_outlined,
                    accent: Theme.of(context).colorScheme.primary,
                    location: locationController.text.trim().isEmpty
                        ? 'Nearby'
                        : locationController.text.trim(),
                    availability: 'Available on request',
                    owner: 'Your listing',
                    rating: 5.0,
                    details: [
                      'Flexible scheduling',
                      'Bring ID at pickup',
                      'Minimum booking: 1 hour',
                    ],
                  ),
                );
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (result != null) {
      setState(() {
        _items.insert(0, result);
      });
    }
  }

  void _openDetails(_RentItem item) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final scheme = Theme.of(context).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withOpacity(0.7),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _DetailChip(label: item.location, icon: Icons.place_outlined),
                  _DetailChip(
                    label: item.availability,
                    icon: Icons.schedule_outlined,
                  ),
                  _DetailChip(
                    label: '${item.rating} rating',
                    icon: Icons.star_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                '₹${item.pricePerHour.toStringAsFixed(0)} / hour',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: item.accent,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Included',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              ...item.details.map(
                (detail) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    '• $detail',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Provider: ${item.owner}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {},
                      child: const Text('Request booking'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RentCard extends StatelessWidget {
  const _RentCard({required this.item, required this.onView});

  final _RentItem item;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: item.accent.withOpacity(0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(item.icon, color: item.accent),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurface.withOpacity(0.7),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${item.pricePerHour.toStringAsFixed(0)} / hour',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: item.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: onView, child: const Text('View')),
        ],
      ),
    );
  }
}

class _DetailChip extends StatelessWidget {
  const _DetailChip({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: scheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: scheme.primary.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: scheme.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _RentItem {
  const _RentItem({
    required this.title,
    required this.subtitle,
    required this.pricePerHour,
    required this.icon,
    required this.accent,
    required this.location,
    required this.availability,
    required this.owner,
    required this.rating,
    required this.details,
  });

  final String title;
  final String subtitle;
  final double pricePerHour;
  final IconData icon;
  final Color accent;
  final String location;
  final String availability;
  final String owner;
  final double rating;
  final List<String> details;
}
