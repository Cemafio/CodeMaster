import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/learning_models.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Card(
    color: color,
    child: Padding(padding: padding, child: child),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onTap});
  final String title;
  final String? action;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleLarge),
      if (action != null)
        TextButton(
          onPressed: onTap,
          child: Text(
            action!,
            style: const TextStyle(
              color: AppTheme.green,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
    ],
  );
}

class CategoryGlyph extends StatelessWidget {
  const CategoryGlyph({super.key, required this.category, this.size = 52});
  final LearningCategory category;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Color(category.colorValue).withValues(alpha: .12),
      borderRadius: BorderRadius.circular(size * .32),
    ),
    child: Icon(
      _icon(category.icon),
      color: Color(category.colorValue),
      size: size * .5,
    ),
  );

  IconData _icon(String key) => switch (key) {
    'signpost' => Icons.signpost_outlined,
    'alt_route' => Icons.alt_route_rounded,
    'traffic' => Icons.traffic_rounded,
    'speed' => Icons.speed_rounded,
    'local_parking' => Icons.local_parking_rounded,
    'intersections' => Icons.call_split_rounded,
    'health_and_safety' => Icons.health_and_safety_rounded,
    _ => Icons.directions_car_filled_rounded,
  };
}

class MiniProgress extends StatelessWidget {
  const MiniProgress({
    super.key,
    required this.value,
    this.color = AppTheme.green,
    this.height = 8,
  });
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: LinearProgressIndicator(
      value: value.clamp(0, 1),
      minHeight: height,
      color: color,
      backgroundColor: color.withValues(alpha: .14),
    ),
  );
}

class DemoPill extends StatelessWidget {
  const DemoPill({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: const Color(0xFFFFF2D8),
      borderRadius: BorderRadius.circular(99),
    ),
    child: const Text(
      'DÉMO',
      style: TextStyle(
        color: Color(0xFF936216),
        fontSize: 10,
        fontWeight: FontWeight.w900,
        letterSpacing: .7,
      ),
    ),
  );
}

class PagePadding extends StatelessWidget {
  const PagePadding({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          child: child,
        ),
      ),
    ),
  );
}
