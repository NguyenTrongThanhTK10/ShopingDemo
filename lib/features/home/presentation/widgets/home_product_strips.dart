import 'package:flutter/material.dart';

import '../../../../app/theme/design_tokens.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../catalog/domain/product.dart';
import '../../../catalog/presentation/widgets/product_card.dart';
import '../../../catalog/presentation/widgets/product_image.dart';

class HomeProductStrip extends StatelessWidget {
  const HomeProductStrip({
    required this.products,
    required this.onSelect,
    super.key,
  });

  static const cardWidth = 164.0;

  final List<Product> products;
  final ValueChanged<Product> onSelect;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: ProductCard.gridItemHeight(context, cardWidth),
    child: ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      scrollDirection: Axis.horizontal,
      itemCount: products.length,
      separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
      itemBuilder: (context, index) {
        final product = products[index];
        return SizedBox(
          width: cardWidth,
          child: ProductCard(
            product: product,
            compact: true,
            onTap: () => onSelect(product),
          ),
        );
      },
    ),
  );
}

class RecentlyViewedStrip extends StatelessWidget {
  const RecentlyViewedStrip({
    required this.products,
    required this.onSelect,
    super.key,
  });

  final List<Product> products;
  final ValueChanged<Product> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textSize = MediaQuery.textScalerOf(context).scale(14);
    final extraWidth = (textSize - 14).clamp(0.0, 24.0) * 3;
    return SizedBox(
      height: (textSize * 4 + 16).clamp(78.0, double.infinity),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
        itemBuilder: (context, index) {
          final product = products[index];
          return SizedBox(
            width: 212 + extraWidth,
            child: Card(
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.lg),
                side: BorderSide(color: colors.outlineVariant),
              ),
              child: InkWell(
                onTap: () => onSelect(product),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Row(
                    spacing: AppSpacing.xs,
                    children: [
                      SizedBox.square(
                        dimension: 56,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: ExcludeSemantics(
                            child: ProductImage(
                              product: product,
                              compact: true,
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.name,
                              style: theme.textTheme.labelMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              formatVnd(product.price),
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: colors.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
