import 'package:flutter/material.dart';

import '../../../../app/theme/design_tokens.dart';
import '../../domain/demo_order.dart';

class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.stage});

  final OrderStage stage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (background, foreground) = switch (stage) {
      OrderStage.completed => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      OrderStage.canceled => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
      _ => (colors.primaryContainer, colors.onPrimaryContainer),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          stage.label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: foreground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
