import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/utils/money_formatter.dart';
import '../../cart/domain/cart_line.dart';
import '../../catalog/presentation/widgets/product_image.dart';
import '../../payment/domain/payment_types.dart';
import '../../payment/presentation/vietqr_payment_screen.dart';
import '../../payment/presentation/vnpay_payment_screen.dart';
import '../../reviews/presentation/providers/review_providers.dart';
import '../../reviews/presentation/widgets/review_form_sheet.dart';
import '../domain/demo_order.dart';
import 'orders_screen.dart';
import 'providers/orders_provider.dart';
import 'widgets/order_actions.dart';
import 'widgets/order_timeline.dart';

class OrderTrackingScreen extends ConsumerWidget {
  const OrderTrackingScreen({
    super.key,
    required this.orderId,
    this.showOrderListLink = false,
  });

  final String orderId;
  final bool showOrderListLink;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final order = ref.watch(
      ordersProvider.select(
        (orders) => orders.where((order) => order.id == orderId).firstOrNull,
      ),
    );
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: (MediaQuery.textScalerOf(context).scale(31) + 18).clamp(
          56.0,
          104.0,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Theo dõi đơn',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(orderId, style: theme.textTheme.bodySmall),
          ],
        ),
        actions: [
          if (showOrderListLink)
            IconButton(
              tooltip: 'Xem tất cả đơn mua',
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(builder: (_) => const OrdersScreen()),
              ),
              icon: const Icon(Icons.receipt_long_outlined),
            ),
        ],
      ),
      body: order == null
          ? const Center(child: Text('Không tìm thấy đơn hàng.'))
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppBreakpoints.formMaxWidth,
                ),
                child: _TrackedOrder(order: order),
              ),
            ),
    );
  }
}

class _TrackedOrder extends StatelessWidget {
  const _TrackedOrder({required this.order});

  final DemoOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final stage = order.stage;
    final completed = stage == OrderStage.completed;
    final paymentLabel = switch ((
      stage,
      order.paymentMethod,
      order.paymentStatus,
    )) {
      (OrderStage.canceled, _, PaymentStatus.pending) => 'Chưa thanh toán',
      (_, PaymentMethod.cod, PaymentStatus.pending) =>
        'Thanh toán khi giao hàng',
      _ => order.paymentStatus.label,
    };
    final canPay =
        stage == OrderStage.awaitingPayment &&
        order.paymentMethod != PaymentMethod.cod;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        OrderTimeline(order: order),
        const SizedBox(height: 12),
        if (canPay)
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => order.paymentMethod == PaymentMethod.vietQr
                    ? VietQrPaymentScreen(order: order, returnToOrder: true)
                    : VnpayPaymentScreen(order: order, returnToOrder: true),
              ),
            ),
            icon: const Icon(Icons.account_balance_wallet_outlined),
            label: const Text('Thanh toán ngay'),
          ),
        OrderActions(order: order),
        const SizedBox(height: 12),
        _OrderSection(
          title: 'Sản phẩm',
          icon: Icons.shopping_bag_outlined,
          children: [
            for (var i = 0; i < order.items.length; i++) ...[
              if (i > 0) const Divider(height: 24),
              _OrderLine(
                line: order.items[i],
                completedOrderId: completed ? order.id : null,
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        _OrderSection(
          title: 'Thông tin nhận hàng',
          icon: Icons.location_on_outlined,
          children: [
            Text('${order.recipient} · ${order.phone}'),
            const SizedBox(height: 4),
            Text(order.address, style: theme.textTheme.bodySmall),
            if (order.note.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Ghi chú: ${order.note}'),
            ],
          ],
        ),
        const SizedBox(height: 12),
        _OrderSection(
          title: 'Chi tiết thanh toán',
          icon: order.paymentMethod.icon,
          children: [
            Text(order.paymentMethod.title),
            Text(paymentLabel, style: theme.textTheme.bodySmall),
            const Divider(height: 24),
            _OrderAmount(label: 'Tiền hàng', amount: order.subtotal),
            _OrderAmount(label: 'Phí giao hàng', amount: order.shippingFee),
            if (order.discount > 0)
              _OrderAmount(
                label: order.voucherCode == null
                    ? 'Ưu đãi'
                    : 'Ưu đãi ${order.voucherCode}',
                amount: -order.discount,
              ),
            const Divider(height: 16),
            Row(
              children: [
                const Expanded(child: Text('Tổng thanh toán')),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    formatVnd(order.total),
                    textAlign: TextAlign.end,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _OrderSection extends StatelessWidget {
  const _OrderSection({
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: colors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title, style: theme.textTheme.titleMedium),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _OrderAmount extends StatelessWidget {
  const _OrderAmount({required this.label, required this.amount});
  final String label;
  final int amount;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodySmall),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            amount < 0 ? '-${formatVnd(-amount)}' : formatVnd(amount),
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      ],
    ),
  );
}

class _OrderLine extends ConsumerWidget {
  const _OrderLine({required this.line, this.completedOrderId});

  final CartLine line;
  final String? completedOrderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderId = completedOrderId;
    final reviews = orderId == null
        ? null
        : ref.watch(productReviewsProvider(line.product.id)).value;
    final alreadyReviewed =
        reviews?.any(
          (review) =>
              review.orderId == orderId && review.variantId == line.variant.id,
        ) ??
        false;
    return Column(
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 48,
                height: 48,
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
                  Text(
                    line.product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${line.variant.label} · x${line.quantity}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(formatVnd(line.subtotal), textAlign: TextAlign.end),
            ),
          ],
        ),
        if (orderId != null)
          Align(
            alignment: Alignment.centerRight,
            child: alreadyReviewed
                ? Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(
                      'Đã đánh giá',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  )
                : TextButton.icon(
                    onPressed: reviews == null
                        ? null
                        : () async {
                            final sent = await showReviewFormSheet(
                              context,
                              targets: [
                                ProductReviewTarget(
                                  orderId: orderId,
                                  product: line.product,
                                  variant: line.variant,
                                ),
                              ],
                            );
                            if (context.mounted && sent == true) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Đã gửi đánh giá của bạn'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          },
                    icon: const Icon(Icons.rate_review_outlined, size: 16),
                    label: const Text('Đánh giá'),
                  ),
          ),
      ],
    );
  }
}
