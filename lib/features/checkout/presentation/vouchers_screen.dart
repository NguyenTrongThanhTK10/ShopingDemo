import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/utils/money_formatter.dart';
import '../../cart/presentation/cart_screen.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../catalog/presentation/product_list_screen.dart';
import '../domain/checkout_quote.dart';
import 'providers/cart_voucher_provider.dart';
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

  void _openCart([String? code]) {
    if (code != null && !ref.read(cartVoucherProvider.notifier).apply(code)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Giỏ hàng hiện chưa đủ điều kiện dùng mã.'),
        ),
      );
      return;
    }
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const CartScreen()));
  }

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
    final cart = _selecting ? null : ref.watch(cartProvider);
    final subtotal = widget.subtotal ?? cart!.selectedSubtotal;
    final currentCode = _selecting
        ? DemoVoucher.find(widget.selectedCode ?? '')?.code
        : ref.watch(cartVoucherProvider);
    final applied = DemoVoucher.find(currentCode ?? '');
    final appliedDiscount = applied?.discountFor(subtotal) ?? 0;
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
      appBar: AppBar(
        title: Text(_selecting ? 'Chọn mã ưu đãi' : 'Ưu đãi của bạn'),
        actions: [
          if (cart != null && !cart.isEmpty)
            IconButton(
              tooltip: 'Xem giỏ hàng',
              onPressed: _openCart,
              icon: const Icon(Icons.shopping_bag_outlined),
            ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.formMaxWidth,
          ),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.local_offer_outlined,
                          color: colors.onPrimaryContainer,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            appliedDiscount > 0
                                ? 'Đã giảm ${formatVnd(appliedDiscount)}'
                                : best == null
                                ? 'Voucher cho đơn mua'
                                : 'Có thể tiết kiệm ${formatVnd(best.discountFor(subtotal))}',
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      subtotal > 0
                          ? '${_selecting ? 'Tiền hàng' : 'Tiền hàng đã chọn trong giỏ'}: ${formatVnd(subtotal)}'
                          : 'Chọn sản phẩm trong giỏ để xem mức giảm.',
                      style: TextStyle(color: colors.onPrimaryContainer),
                    ),
                    if (appliedDiscount > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Đang áp dụng $currentCode',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ],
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
                  for (final (filter, label) in [
                    (
                      _VoucherFilter.all,
                      'Tất cả (${DemoVoucher.available.length})',
                    ),
                    (_VoucherFilter.eligible, 'Dùng được ($eligibleCount)'),
                    (_VoucherFilter.saved, 'Đã lưu (${saved.length})'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _filter == filter,
                      showCheckmark: false,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                      side: BorderSide(
                        color: _filter == filter
                            ? colors.primary
                            : colors.outlineVariant,
                      ),
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (vouchers.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 24,
                    horizontal: 12,
                  ),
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
                  selected: voucher.code == currentCode && appliedDiscount > 0,
                  onSave: () => ref
                      .read(savedVouchersProvider.notifier)
                      .toggle(voucher.code),
                  onApply: () => _selecting
                      ? _apply(voucher.code)
                      : _openCart(voucher.code),
                ),
                const SizedBox(height: 12),
              ],
              if (cart != null && !cart.isEmpty && best == null)
                OutlinedButton.icon(
                  onPressed: _openCart,
                  icon: const Icon(Icons.shopping_bag_outlined),
                  label: const Text('Xem giỏ hàng'),
                ),
              if (!_selecting && best == null)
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
                'Ưu đãi mẫu · Mỗi đơn dùng một mã để giảm tiền hàng. Mã lưu được giữ trong phiên sử dụng.',
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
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
        borderRadius: BorderRadius.circular(AppRadius.lg),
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
                selected ? 'Đang áp dụng' : 'Mức giảm tốt nhất',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.secondary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              voucher.description.replaceAll(' ₫', '\u00a0₫'),
              style: theme.textTheme.titleMedium,
            ),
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
            else ...[
              if (eligible && !selected) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: onApply,
                    child: const Text('Áp dụng vào giỏ'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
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
          ],
        ),
      ),
    );
  }
}
