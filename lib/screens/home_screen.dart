import 'package:flutter/material.dart';

import '../widgets/app_background.dart';
import '../widgets/delayed_reveal.dart';
import '../widgets/feature_card.dart';
import '../widgets/section_header.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppBackground(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DelayedReveal(
              child: Text(
                'CropAI Field Desk',
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 8),
            DelayedReveal(
              delay: const Duration(milliseconds: 120),
              child: Text(
                'Scan leaves, track field health, and plan next actions with one tap.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface.withOpacity(0.7),
                ),
              ),
            ),
            const SizedBox(height: 24),
            DelayedReveal(
              delay: const Duration(milliseconds: 200),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: LinearGradient(
                    colors: [
                      scheme.primary.withOpacity(0.9),
                      scheme.tertiary.withOpacity(0.85),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today\'s Priority',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white70,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Run a quick crop health scan before irrigation.',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            '2 scans pending',
                            style: TextStyle(color: Colors.white),
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          Icons.local_florist_rounded,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),
            DelayedReveal(
              delay: const Duration(milliseconds: 260),
              child: const SectionHeader(
                title: 'Field Tools',
                subtitle: 'Everything you need, organized by task.',
              ),
            ),
            const SizedBox(height: 16),
            DelayedReveal(
              delay: const Duration(milliseconds: 320),
              child: FeatureCard(
                icon: Icons.local_florist_rounded,
                title: 'Crop Disease Detection',
                subtitle: 'Capture a leaf photo and get ranked predictions.',
                accent: scheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 380),
              child: FeatureCard(
                icon: Icons.smart_toy_rounded,
                title: 'AI Agronomy Chat',
                subtitle:
                    'Ask for treatment steps, fertilizer plans, and alerts.',
                accent: scheme.tertiary,
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 440),
              child: FeatureCard(
                icon: Icons.storefront_rounded,
                title: 'Market Prices',
                subtitle: 'See daily crop rates and nearest buyer options.',
                accent: scheme.secondary,
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 500),
              child: FeatureCard(
                icon: Icons.cloud_outlined,
                title: 'Weather Recommendation',
                subtitle: 'Plan spraying and harvest windows with confidence.',
                accent: scheme.primary.withOpacity(0.8),
              ),
            ),
            const SizedBox(height: 12),
            DelayedReveal(
              delay: const Duration(milliseconds: 560),
              child: FeatureCard(
                icon: Icons.agriculture_rounded,
                title: 'Equipment Renting',
                subtitle:
                    'Browse tractors, sprayers, and harvesters on demand.',
                accent: scheme.tertiary.withOpacity(0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
