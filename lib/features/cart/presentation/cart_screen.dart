import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shopingdemo/app/theme/design_tokens.dart';
import 'package:shopingdemo/core/utils/money_formatter.dart';
import 'package:shopingdemo/features/cart/domain/cart_line.dart';
import 'package:shopingdemo/features/cart/presentation/providers/cart_provider.dart';
import 'package:shopingdemo/features/catalog/presentation/product_list_screen.dart';
import 'package:shopingdemo/features/catalog/presentation/product_detail_screen.dart';
import 'package:shopingdemo/features/catalog/presentation/widgets/product_image.dart';
import 'package:shopingdemo/features/catalog/presentation/widgets/quantity_stepper.dart';
import 'package:shopingdemo/features/chat/presentation/chat_screen.dart';
import 'package:shopingdemo/features/checkout/presentation/checkout_screen.dart';
import 'package:shopingdemo/features/checkout/presentation/providers/cart_voucher_provider.dart';
import 'package:shopingdemo/features/checkout/domain/checkout_quote.dart';
import 'package:shopingdemo/features/checkout/presentation/widgets/voucher_summary_card.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final voucherCode = ref.watch(cartVoucherProvider);
    final voucher = DemoVoucher.find(voucherCode ?? '');
    final discount = voucher?.discountFor(cart.selectedSubtotal) ?? 0;

    return Scaffold(
      appBar: AppBar(title: Text('Giỏ hàng (${cart.totalQuantity})')),
      body: cart.isEmpty
          ? const _EmptyCart()
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppBreakpoints.formMaxWidth,
                ),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
                  children: [
                    for (final shop in _groupByShop(cart.items).entries) ...[
                      _ShopCartCard(
                        key: ValueKey(shop.key),
                        shopId: shop.key,
                        shopName: shop.value.first.product.shopName,
                        lines: shop.value,
                      ),
                      const SizedBox(height: 12),
                    ],
                    VoucherSummaryCard(
                      subtotal: cart.selectedSubtotal,
                      voucherCode: voucherCode,
                      onChanged: (code) {
                        final notifier = ref.read(cartVoucherProvider.notifier);
                        if (code == null) {
                          notifier.remove();
                        } else if (!notifier.apply(code)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Giỏ hàng hiện chưa đủ điều kiện dùng mã.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : _CartCheckoutBar(
              selectedCount: cart.selectedCount,
              subtotal: cart.selectedSubtotal,
              discount: discount,
              voucherCode: discount > 0 ? voucherCode : null,
            ),
    );
  }
}

Map<String, List<CartLine>> _groupByShop(List<CartLine> lines) {
  final grouped = <String, List<CartLine>>{};
  for (final line in lines) {
    grouped.putIfAbsent(line.product.shopId, () => []).add(line);
  }
  return grouped;
}

class _ShopCartCard extends ConsumerWidget {
  const _ShopCartCard({
    super.key,
    required this.shopId,
    required this.shopName,
    required this.lines,
  });

  final String shopId;
  final String shopName;
  final List<CartLine> lines;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final selected = lines.where((line) => line.selected).length;
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 12, 2),
            child: Row(
              children: [
                Checkbox(
                  key: ValueKey('select-shop-$shopId'),
                  semanticLabel: 'Chọn tất cả sản phẩm của $shopName',
                  tristate: true,
                  value: selected == 0
                      ? false
                      : selected == lines.length
                      ? true
                      : null,
                  onChanged: (_) => ref
                      .read(cartProvider.notifier)
                      .selectShop(shopId, selected != lines.length),
                ),
                Icon(
                  Icons.storefront_outlined,
                  size: 20,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    shopName,
                    style: Theme.of(context).textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Chat với $shopName',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ChatScreen(
                        shopId: shopId,
                        shopName: shopName,
                        product: lines.first.product,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.forum_rounded),
                ),
              ],
            ),
          ),
          for (final line in lines) ...[
            const Divider(height: 1, indent: 12, endIndent: 12),
            _CartLineTile(key: ValueKey(line.id), line: line),
          ],
        ],
      ),
    );
  }
}

class _CartLineTile extends ConsumerWidget {
  const _CartLineTile({super.key, required this.line});

  final CartLine line;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final notifier = ref.read(cartProvider.notifier);
    final stock = line.variant.stock;

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 10, 10, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            value: line.selected,
            onChanged: (value) =>
                notifier.toggleSelected(line.variant.id, value ?? false),
            semanticLabel: 'Chọn ${line.product.name}',
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 60,
              height: 60,
              child: ProductImage(
                product: line.product,
                imageIndex: line.variant.imageIndex ?? 0,
                compact: true,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ProductDetailScreen(
                              productId: line.product.id,
                              initialVariantId: line.variant.id,
                              initialImageIndex: line.variant.imageIndex ?? 0,
                            ),
                          ),
                        ),
                        child: Text(
                          line.product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w500),
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Xóa ${line.product.name}',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => notifier.remove(line.variant.id),
                      icon: const Icon(Icons.delete_outline, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  line.variant.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(
                  formatVnd(line.variant.price),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                QuantityStepper(
                  quantity: line.quantity,
                  stock: stock,
                  onChanged: (quantity) =>
                      notifier.updateQuantity(line.variant.id, quantity),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartCheckoutBar extends ConsumerWidget {
  const _CartCheckoutBar({
    required this.selectedCount,
    required this.subtotal,
    required this.discount,
    required this.voucherCode,
  });

  final int selectedCount;
  final int subtotal;
  final int discount;
  final String? voucherCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final cart = ref.watch(cartProvider);
    final theme = Theme.of(context);
    final allSelected = selectedCount == cart.items.length;
    void toggleSelection() =>
        ref.read(cartProvider.notifier).selectAll(!allSelected);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.formMaxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      MergeSemantics(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          onTap: toggleSelection,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Checkbox(
                                key: const ValueKey('select-all-cart'),
                                tristate: true,
                                value: allSelected
                                    ? true
                                    : selectedCount == 0
                                    ? false
                                    : null,
                                onChanged: (_) => toggleSelection(),
                              ),
                              const Text('Tất cả'),
                              const SizedBox(width: 8),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          'Đã chọn $selectedCount/${cart.items.length}',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Tạm tính', style: theme.textTheme.bodySmall),
                            Text(
                              formatVnd(subtotal - discount),
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: colors.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (discount > 0)
                              Text(
                                'Giảm ${formatVnd(discount)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.secondary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                          ),
                          onPressed: selectedCount == 0
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CheckoutScreen(
                                      initialVoucherCode: voucherCode,
                                    ),
                                  ),
                                ),
                          child: const Text(
                            'Thanh toán',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmptyCart extends StatelessWidget {
  const _EmptyCart();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 72, color: colors.primary),
            const SizedBox(height: 16),
            Text(
              'Giỏ hàng đang trống',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Khám phá sản phẩm và thêm món bạn thích vào giỏ hàng.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) => const ProductListScreen(),
                ),
              ),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Mua sắm ngay'),
            ),
          ],
        ),
      ),
    );
  }
}
