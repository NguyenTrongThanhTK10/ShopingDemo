import 'package:flutter/material.dart';

import '../../../../app/theme/design_tokens.dart';
import '../../domain/demo_order.dart';
import 'order_status_badge.dart';

class OrderTimeline extends StatelessWidget {
  const OrderTimeline({super.key, required this.order});

  final DemoOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final stage = order.stage;
    final events = order.events.reversed.toList(growable: false);
    final next = switch (stage) {
      OrderStage.awaitingPayment =>
        'Thanh toán xong, đơn sẽ chuyển sang chờ xác nhận.',
      OrderStage.awaitingConfirmation =>
        'Đơn sẽ được chuẩn bị sau khi xác nhận.',
      OrderStage.awaitingPickup => 'Đơn đang được chuẩn bị để bàn giao.',
      OrderStage.shipping => 'Đơn đang trên đường đến địa chỉ nhận hàng.',
      OrderStage.completed => 'Bạn có thể đánh giá sản phẩm hoặc mua lại.',
      OrderStage.canceled =>
        order.cancellationReason == null
            ? null
            : 'Lý do: ${order.cancellationReason}',
    };
    final showDelivery =
        stage == OrderStage.awaitingConfirmation ||
        stage == OrderStage.awaitingPickup ||
        stage == OrderStage.shipping;

    return Card(
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hành trình đơn hàng', style: theme.textTheme.titleMedium),
            const SizedBox(height: 10),
            OrderStatusBadge(stage: stage),
            if (next != null) ...[const SizedBox(height: 8), Text(next)],
            if (showDelivery) ...[
              const SizedBox(height: 4),
              Text(
                '${order.delivery.label} · ${order.delivery.estimate} (mô phỏng)',
                style: theme.textTheme.bodySmall,
              ),
            ],
            if (events.isNotEmpty) ...[
              const Divider(height: 24),
              for (var index = 0; index < events.length; index++)
                _TimelineEvent(
                  event: events[index],
                  latest: index == 0,
                  last: index == events.length - 1,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TimelineEvent extends StatelessWidget {
  const _TimelineEvent({
    required this.event,
    required this.latest,
    required this.last,
  });

  final OrderEvent event;
  final bool latest;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dotColor = latest ? colors.primary : colors.onSurfaceVariant;
    final date = event.at.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                const SizedBox(height: 4),
                Icon(
                  latest ? Icons.radio_button_checked : Icons.circle_outlined,
                  size: 14,
                  color: dotColor,
                ),
                if (!last)
                  Expanded(
                    child: VerticalDivider(
                      color: colors.outlineVariant,
                      width: 14,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: latest ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                  Text(
                    '${two(date.day)}/${two(date.month)} ${two(date.hour)}:${two(date.minute)}',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
