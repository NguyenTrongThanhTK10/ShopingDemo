import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../cart/presentation/providers/cart_provider.dart';
import '../../domain/checkout_quote.dart';

final cartVoucherProvider = NotifierProvider<CartVoucherNotifier, String?>(
  CartVoucherNotifier.new,
);

class CartVoucherNotifier extends Notifier<String?> {
  @override
  String? build() {
    ref.listen(cartProvider.select((cart) => cart.selectedSubtotal), (
      _,
      subtotal,
    ) {
      final voucher = DemoVoucher.find(state ?? '');
      if (voucher != null && voucher.discountFor(subtotal) == 0) state = null;
    });
    return null;
  }

  bool apply(String code) {
    final voucher = DemoVoucher.find(code);
    final subtotal = ref.read(cartProvider).selectedSubtotal;
    if (voucher == null || voucher.discountFor(subtotal) == 0) return false;
    state = voucher.code;
    return true;
  }

  void remove() => state = null;
}
