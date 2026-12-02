import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/utils/money_formatter.dart';
import '../../catalog/domain/filter_products.dart';
import '../../catalog/presentation/widgets/product_image.dart';
import '../domain/demo_order.dart';
import 'order_tracking_screen.dart';
import 'providers/orders_provider.dart';
import 'widgets/order_status_badge.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key, this.initialStage});

  final OrderStage? initialStage;

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String _query = '';
  bool _searching = false;

  @override
  Widget build(BuildContext context) {
    final query = normalizeVietnameseSearchText(_query);
    final orders = ref
        .watch(ordersProvider)
        .where(
          (order) => normalizeVietnameseSearchText(
            '${order.id} ${order.recipient} ${order.items.map((line) => line.product.name).join(' ')}',
          ).contains(query),
        )
        .toList();
    return DefaultTabController(
      length: OrderStage.values.length + 1,
      initialIndex: widget.initialStage == null
          ? 0
          : OrderStage.values.indexOf(widget.initialStage!) + 1,
      child: Scaffold(
        appBar: AppBar(
          title: _searching
              ? TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Mã đơn, tên sản phẩm...',
                    border: InputBorder.none,
                  ),
                  onChanged: (value) => setState(() => _query = value),
                )
              : const Text('Đơn mua'),
          actions: [
            IconButton(
              tooltip: _searching ? 'Đóng tìm kiếm' : 'Tìm đơn hàng',
              onPressed: () => setState(() {
                _searching = !_searching;
                _query = '';
              }),
              icon: Icon(_searching ? Icons.close : Icons.search),
            ),
          ],
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              const Tab(text: 'Tất cả'),
              for (final stage in OrderStage.values) Tab(text: stage.label),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OrdersTab(orders: orders, searching: query.isNotEmpty),
            for (final stage in OrderStage.values)
              _OrdersTab(
                orders: orders.where((order) => order.stage == stage).toList(),
                stage: stage,
                searching: query.isNotEmpty,
              ),
          ],
        ),
      ),
    );
  }
}

class _OrdersTab extends StatelessWidget {
  const _OrdersTab({required this.orders, this.stage, this.searching = false});

  final List<DemoOrder> orders;
  final OrderStage? stage;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) return _EmptyOrders(stage: stage, searching: searching);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppBreakpoints.formMaxWidth,
        ),
        child: ListView.separated(
          key: PageStorageKey(stage),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          itemCount: orders.length + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            if (index == 0) return const _DemoNotice();
            return _OrderCard(order: orders[index - 1]);
          },
        ),
      ),
    );
  }
}

class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: colors.onPrimaryContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Đơn mẫu chỉ lưu trong phiên sử dụng ứng dụng này.',
              style: TextStyle(color: colors.onPrimaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final DemoOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final first = order.items.firstOrNull;
    final itemCount = order.items.fold<int>(
      0,
      (sum, line) => sum + line.quantity,
    );
    final finished =
        order.stage == OrderStage.completed ||
        order.stage == OrderStage.canceled;
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => OrderTrackingScreen(orderId: order.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(order.id, style: theme.textTheme.titleSmall),
                  OrderStatusBadge(stage: order.stage),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _formatDate(order.createdAt),
                style: theme.textTheme.bodySmall,
              ),
              if (first != null) ...[
                const SizedBox(height: 14),
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: ProductImage(
                          product: first.product,
                          imageIndex: first.variant.imageIndex ?? 0,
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
                            first.product.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '$itemCount sản phẩm',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              const Divider(height: 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatVnd(order.total),
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      finished ? 'Xem chi tiết' : 'Theo dõi đơn',
                      textAlign: TextAlign.end,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colors.primary,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.primary,
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders({this.stage, this.searching = false});

  final OrderStage? stage;
  final bool searching;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined, size: 72, color: colors.primary),
            const SizedBox(height: 16),
            Text(
              searching
                  ? 'Không tìm thấy đơn phù hợp'
                  : stage == null
                  ? 'Chưa có đơn hàng'
                  : 'Chưa có đơn ${stage!.label.toLowerCase()}',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              searching
                  ? 'Thử tìm theo mã đơn hoặc tên sản phẩm khác.'
                  : stage == null
                  ? 'Các đơn hàng mẫu đã đặt sẽ xuất hiện tại đây trong phiên sử dụng.'
                  : 'Đơn hàng ở trạng thái này sẽ xuất hiện tại đây.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

String _formatDate(DateTime value) {
  final local = value.toLocal();
  String two(int number) => number.toString().padLeft(2, '0');
  return '${two(local.day)}/${two(local.month)}/${local.year} '
      '${two(local.hour)}:${two(local.minute)}';
}
