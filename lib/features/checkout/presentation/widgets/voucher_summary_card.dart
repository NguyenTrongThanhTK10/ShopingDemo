import 'package:flutter/material.dart';

import '../../../../core/utils/money_formatter.dart';
import '../../domain/checkout_quote.dart';
import '../vouchers_screen.dart';

/// A shared, explicit voucher selection for cart and checkout subtotals.
class VoucherSummaryCard extends StatelessWidget {
  const VoucherSummaryCard({
    super.key,
    required this.subtotal,
    required this.voucherCode,
    required this.onChanged,
  });

  final int subtotal;
  final String? voucherCode;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final selected = DemoVoucher.find(voucherCode ?? '');
    final applied = selected != null && selected.discountFor(subtotal) > 0
        ? selected
        : null;
    final best = DemoVoucher.bestFor(subtotal);
    final next = DemoVoucher.nextToUnlock(subtotal);
    final canImprove =
        best != null &&
        best.discountFor(subtotal) > (applied?.discountFor(subtotal) ?? 0);
    final subtitle = subtotal == 0
        ? 'Chọn sản phẩm để xem mã phù hợp'
        : applied != null
        ? 'Đã giảm ${formatVnd(applied.discountFor(subtotal))} tiền hàng'
        : best != null
        ? 'Có thể giảm ${formatVnd(best.discountFor(subtotal))} với ${best.code}'
        : next != null
        ? 'Còn ${formatVnd(next.spendNeeded(subtotal))} để dùng ${next.code}'
        : 'Xem điều kiện các mã ưu đãi';

    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            leading: Icon(
              Icons.confirmation_number_outlined,
              color: colors.primary,
            ),
            title: Text(applied?.code ?? 'Chọn mã ưu đãi'),
            subtitle: Text(subtitle),
            trailing: applied == null
                ? const Icon(Icons.chevron_right)
                : IconButton(
                    tooltip: 'Bỏ mã ưu đãi',
                    onPressed: () => onChanged(null),
                    icon: const Icon(Icons.close),
                  ),
            onTap: () async {
              final code = await Navigator.of(context).push<String>(
                MaterialPageRoute(
                  builder: (_) => VouchersScreen(
                    subtotal: subtotal,
                    selectedCode: applied?.code,
                  ),
                ),
              );
              if (context.mounted && code != null) onChanged(code);
            },
          ),
          if (canImprove)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: FilledButton.tonalIcon(
                key: const ValueKey('apply-best-voucher'),
                onPressed: () => onChanged(best.code),
                icon: const Icon(Icons.auto_awesome_outlined, size: 18),
                label: Text(
                  applied == null ? 'Dùng mã tốt nhất' : 'Đổi sang mã lợi hơn',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          if (applied != null && !canImprove)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                'Bạn đang dùng mã tiết kiệm nhất cho đơn này',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.secondary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
