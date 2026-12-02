import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/design_tokens.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../reviews/presentation/providers/review_providers.dart';
import '../../../wishlist/presentation/providers/wishlist_provider.dart';
import '../../domain/product.dart';
import 'product_image.dart';

class ProductCard extends ConsumerWidget {
  const ProductCard({
    required this.product,
    required this.onTap,
    this.compact = false,
    this.displayPrice,
    super.key,
  });

  final Product product;
  final VoidCallback onTap;
  final bool compact;
  final int? displayPrice;

  static double gridItemHeight(BuildContext context, double width) {
    final scale = MediaQuery.textScalerOf(context).scale(16);
    return width * .8 + 140 + (scale - 16).clamp(0.0, double.infinity) * 5;
  }

  static SliverGridDelegate gridDelegate(BuildContext context, double width) {
    const spacing = 12.0;
    final columns = (width / 220).ceil().clamp(1, 6);
    final itemWidth = (width - (columns - 1) * spacing) / columns;
    return SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: columns,
      mainAxisExtent: gridItemHeight(context, itemWidth),
      mainAxisSpacing: spacing,
      crossAxisSpacing: spacing,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final favorite = ref.watch(wishlistProvider).contains(product.id);
    final summary = ref.watch(productReviewSummaryProvider(product.id));
    final ratingLabel = summary == null
        ? product.rating.toStringAsFixed(1)
        : summary.count == 0
        ? 'Mới'
        : summary.average.toStringAsFixed(1);
    final oldPrice = product.oldPrice;
    final price = displayPrice ?? product.price;
    final hasDiscount =
        oldPrice != null && oldPrice > price && price == product.price;
    final discount = oldPrice == null || oldPrice <= product.price
        ? 0
        : ((oldPrice - product.price) * 100 / oldPrice).round();
    final shippingTooltip = [
      if (product.deliveryEstimate != null)
        'Giao dự kiến ${product.deliveryEstimate}',
      if (product.shipFrom != null) 'Gửi từ ${product.shipFrom}',
    ].join(' · ');

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(5, 5, 5, 0),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      child: ProductImage(product: product, compact: true),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: IconButton.filledTonal(
                      tooltip: favorite ? 'Bỏ yêu thích' : 'Yêu thích sản phẩm',
                      isSelected: favorite,
                      style: IconButton.styleFrom(
                        backgroundColor: colors.surface.withValues(alpha: .94),
                        foregroundColor: colors.primary,
                        fixedSize: const Size(40, 40),
                        iconSize: 20,
                      ),
                      onPressed: () => ref
                          .read(wishlistProvider.notifier)
                          .toggle(product.id),
                      icon: AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : AppMotion.quick,
                        switchInCurve: Curves.easeOutCubic,
                        child: Icon(
                          favorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey(favorite),
                        ),
                      ),
                    ),
                  ),
                  if (hasDiscount)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          child: Text(
                            '-$discount%',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onPrimaryContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: compact
                  ? const EdgeInsets.fromLTRB(10, 8, 10, 9)
                  : const EdgeInsets.fromLTRB(12, 10, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height:
                        MediaQuery.textScalerOf(context)
                            .scale(compact ? 12.5 : 14) *
                        1.22 *
                        2,
                    child: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: -.15,
                        height: 1.22,
                        fontSize: compact ? 12.5 : 14,
                      ),
                    ),
                  ),
                  Text(
                    product.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  SizedBox(height: compact ? 3 : 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      formatVnd(price),
                      maxLines: 1,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: colors.primary,
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 16 : 18,
                      ),
                    ),
                  ),
                  if (hasDiscount)
                    Text(
                      formatVnd(oldPrice),
                      style: theme.textTheme.labelSmall?.copyWith(
                        decoration: TextDecoration.lineThrough,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  SizedBox(height: compact ? 3 : 4),
                  Row(
                    children: [
                      Icon(
                        Icons.star_rounded,
                        size: compact ? 12 : 14,
                        color: colors.tertiary,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        ratingLabel,
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w500,
                          fontSize: compact ? 10 : null,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '·  Đã bán ${product.soldCount}',
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                            fontSize: compact ? 10 : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (shippingTooltip.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    _ProductMetaLine(
                      deliveryEstimate: product.deliveryEstimate,
                      shipFrom: product.shipFrom,
                      tooltip: shippingTooltip,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductMetaLine extends StatelessWidget {
  const _ProductMetaLine({
    required this.deliveryEstimate,
    required this.shipFrom,
    required this.tooltip,
  });

  final String? deliveryEstimate;
  final String? shipFrom;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final labelStyle = Theme.of(context).textTheme.labelSmall
        ?.copyWith(fontSize: 10, height: 1.15, color: colors.onSurfaceVariant);
    return Tooltip(
      message: tooltip,
      child: Row(
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (deliveryEstimate != null)
                    Text(deliveryEstimate!, maxLines: 1, style: labelStyle),
                  if (deliveryEstimate != null && shipFrom != null)
                    Text(' · ', style: labelStyle),
                  if (shipFrom != null) ...[
                    Icon(
                      Icons.location_on_outlined,
                      size: 12,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 2),
                    Text(shipFrom!, maxLines: 1, style: labelStyle),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
