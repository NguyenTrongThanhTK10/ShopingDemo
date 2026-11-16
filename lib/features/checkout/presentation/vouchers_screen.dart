import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/money_formatter.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../catalog/presentation/product_list_screen.dart';
import '../domain/checkout_quote.dart';
import 'providers/saved_vouchers_provider.dart';

enum _VoucherFilter { all, eligible, saved }

class VouchersScreen extends ConsumerStatefulWidget {
  const VouchersScreen({super.key, this.subtotal, this.selectedCode});

  /// Checkout uses its own snapshot; browsing uses the current selected cart.
  final int? subtotal;
  final String? selectedCode;

  @override
  ConsumerState<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends ConsumerState<VouchersScreen> {
  final _code = TextEditingController();
  String? _error;
  _VoucherFilter _filter = _VoucherFilter.all;

  bool get _selecting => widget.subtotal != null;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _apply(String code) {
    if (!_selecting) return;
    final voucher = DemoVoucher.find(code);
    if (voucher == null) {
      setState(() => _error = 'Mã ưu đãi không tồn tại.');
      return;
    }
    if (voucher.discountFor(widget.subtotal!) == 0) {
      setState(
        () => _error =
            'Còn thiếu ${formatVnd(voucher.spendNeeded(widget.subtotal!))} tiền hàng để dùng mã này.',
      );
      return;
    }
    Navigator.of(context).pop(voucher.code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final subtotal =
        widget.subtotal ?? ref.watch(cartProvider).selectedSubtotal;
    final saved = ref.watch(savedVouchersProvider);
    final best = DemoVoucher.bestFor(subtotal);
    final eligibleCount = DemoVoucher.available
        .where((voucher) => voucher.discountFor(subtotal) > 0)
        .length;
    final vouchers =
        DemoVoucher.available.where((voucher) {
          return switch (_filter) {
            _VoucherFilter.all => true,
            _VoucherFilter.eligible => voucher.discountFor(subtotal) > 0,
            _VoucherFilter.saved => saved.contains(voucher.code),
          };
        }).toList()..sort((a, b) {
          final discount = b
              .discountFor(subtotal)
              .compareTo(a.discountFor(subtotal));
          return discount != 0
              ? discount
              : a.minimumSpend.compareTo(b.minimumSpend);
        });

    return Scaffold(
      appBar: AppBar(title: const Text('Ưu đãi của bạn')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: colors.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.local_offer_outlined,
                  color: colors.onPrimaryContainer,
                ),
                const SizedBox(height: 12),
                Text(
                  best == null
                      ? 'Chọn mã, mua sắm tiết kiệm'
                      : 'Có thể tiết kiệm ${formatVnd(best.discountFor(subtotal))}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtotal > 0
                      ? '${_selecting ? 'Tiền hàng' : 'Tiền hàng đã chọn trong giỏ'}: ${formatVnd(subtotal)}'
                      : 'Lưu mã yêu thích và xem điều kiện trước khi mua.',
                  style: TextStyle(color: colors.onPrimaryContainer),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_selecting) ...[
            TextField(
              key: const ValueKey('voucher-code-input'),
              controller: _code,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              textInputAction: TextInputAction.done,
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: _apply,
              decoration: InputDecoration(
                labelText: 'Nhập mã ưu đãi',
                errorText: _error,
                errorMaxLines: 3,
                suffixIcon: IconButton(
                  tooltip: 'Áp dụng mã',
                  onPressed: () => _apply(_code.text),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: Text('Tất cả (${DemoVoucher.available.length})'),
                selected: _filter == _VoucherFilter.all,
                onSelected: (_) => setState(() => _filter = _VoucherFilter.all),
              ),
              ChoiceChip(
                label: Text('Dùng được ($eligibleCount)'),
                selected: _filter == _VoucherFilter.eligible,
                onSelected: (_) =>
                    setState(() => _filter = _VoucherFilter.eligible),
              ),
              ChoiceChip(
                label: Text('Đã lưu (${saved.length})'),
                selected: _filter == _VoucherFilter.saved,
                onSelected: (_) =>
                    setState(() => _filter = _VoucherFilter.saved),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (vouchers.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 12),
              child: Column(
                children: [
                  Icon(
                    Icons.confirmation_number_outlined,
                    size: 40,
                    color: colors.onSurfaceVariant,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    _filter == _VoucherFilter.saved
                        ? 'Bạn chưa lưu mã ưu đãi nào'
                        : 'Chưa có mã phù hợp với tiền hàng đã chọn',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () =>
                        setState(() => _filter = _VoucherFilter.all),
                    child: const Text('Xem tất cả mã'),
                  ),
                ],
              ),
            ),
          for (final voucher in vouchers) ...[
            _VoucherCard(
              voucher: voucher,
              subtotal: subtotal,
              selecting: _selecting,
              saved: saved.contains(voucher.code),
              recommended: voucher.code == best?.code,
              selected: voucher.code == widget.selectedCode,
              onSave: () =>
                  ref.read(savedVouchersProvider.notifier).toggle(voucher.code),
              onApply: () => _apply(voucher.code),
            ),
            const SizedBox(height: 12),
          ],
          if (!_selecting)
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ProductListScreen(),
                ),
              ),
              icon: const Icon(Icons.storefront_outlined),
              label: const Text('Mua sắm ngay'),
            ),
          const SizedBox(height: 12),
          Text(
            'Ưu đãi mẫu · Mỗi đơn dùng một mã, giảm tiền hàng và không gồm phí giao. Mã đã lưu chỉ giữ trong phiên sử dụng.',
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard({
    required this.voucher,
    required this.subtotal,
    required this.selecting,
    required this.saved,
    required this.recommended,
    required this.selected,
    required this.onSave,
    required this.onApply,
  });

  final DemoVoucher voucher;
  final int subtotal;
  final bool selecting;
  final bool saved;
  final bool recommended;
  final bool selected;
  final VoidCallback onSave;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final discount = voucher.discountFor(subtotal);
    final remaining = voucher.spendNeeded(subtotal);
    final eligible = discount > 0;
    return Card(
      key: ValueKey('voucher-${voucher.code}'),
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: recommended ? colors.primary : colors.outlineVariant,
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.confirmation_number_outlined,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    voucher.code,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.primary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Sao chép ${voucher.code}',
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: voucher.code));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Đã sao chép mã ${voucher.code}')),
                    );
                  },
                  icon: const Icon(Icons.copy_outlined, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (recommended || selected) ...[
              Text(
                selected ? 'ĐANG CHỌN' : 'TIẾT KIỆM NHẤT CHO ĐƠN NÀY',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(voucher.description, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Đơn từ ${formatVnd(voucher.minimumSpend)} · Không gồm phí giao hàng',
              style: theme.textTheme.bodySmall,
            ),
            if (eligible) ...[
              const SizedBox(height: 12),
              Text(
                'Giảm ${formatVnd(discount)} cho tiền hàng đã chọn',
                style: TextStyle(
                  color: colors.secondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ] else if (subtotal > 0) ...[
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: (subtotal / voucher.minimumSpend).clamp(0.0, 1.0),
                semanticsLabel:
                    'Tiến độ mã ${voucher.code}, còn thiếu ${formatVnd(remaining)} tiền hàng',
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 8),
              Text(
                'Còn thiếu ${formatVnd(remaining)} tiền hàng',
                style: theme.textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            if (selecting)
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: eligible ? onApply : null,
                  child: Text(
                    selected
                        ? 'Giữ mã này'
                        : eligible
                        ? 'Dùng mã này'
                        : 'Chưa đủ điều kiện',
                  ),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onSave,
                  icon: Icon(
                    saved
                        ? Icons.bookmark_added_outlined
                        : Icons.bookmark_add_outlined,
                    size: 20,
                  ),
                  label: Text(saved ? 'Đã lưu mã' : 'Lưu mã'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
