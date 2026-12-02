import 'package:flutter/material.dart';

import '../../../../app/theme/design_tokens.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../catalog/domain/product.dart';
import '../../../catalog/presentation/widgets/product_image.dart';

enum LiveProductSheetAction { pin, details, addToCart }

typedef LiveProductSheetResult = (int index, LiveProductSheetAction action);

class LiveProductSheet extends StatelessWidget {
  const LiveProductSheet({
    super.key,
    required this.products,
    required this.pinnedIndex,
  });

  final List<Product> products;
  final int pinnedIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: .63,
        minChildSize: .36,
        maxChildSize: .88,
        builder: (context, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sản phẩm trong live mẫu',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng danh sách',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, index) => _LiveProductTile(
                  product: products[index],
                  pinned: index == pinnedIndex,
                  onAction: (action) =>
                      Navigator.of(context).pop((index, action)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveProductTile extends StatelessWidget {
  const _LiveProductTile({
    required this.product,
    required this.pinned,
    required this.onAction,
  });

  final Product product;
  final bool pinned;
  final ValueChanged<LiveProductSheetAction> onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final inStock = product.variants.any((variant) => variant.stock > 0);
    return Material(
      color: pinned
          ? colors.primaryContainer.withValues(alpha: .45)
          : colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(
          color: pinned
              ? colors.primary.withValues(alpha: .45)
              : colors.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    onTap: () => onAction(LiveProductSheetAction.details),
                    child: Row(
                      children: [
                        LiveProductPhoto(product: product),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium,
                              ),
                              Text(
                                formatVnd(product.price),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  tooltip: pinned ? 'Đang ghim' : 'Ghim ${product.name}',
                  onPressed: pinned
                      ? null
                      : () => onAction(LiveProductSheetAction.pin),
                  icon: Icon(
                    pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                    size: 19,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                key: ValueKey('live-choose-${product.id}'),
                onPressed: inStock
                    ? () => onAction(LiveProductSheetAction.addToCart)
                    : null,
                icon: const Icon(Icons.add_shopping_cart_rounded, size: 18),
                label: Text(
                  inStock ? 'Chọn mua' : 'Hết hàng',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: inStock ? colors.primary : colors.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LiveProductPhoto extends StatelessWidget {
  const LiveProductPhoto({super.key, required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.md),
    child: SizedBox(
      width: 50,
      height: 50,
      child: ProductImage(product: product, compact: true),
    ),
  );
}
