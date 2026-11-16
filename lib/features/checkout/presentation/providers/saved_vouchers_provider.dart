import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/checkout_quote.dart';

final savedVouchersProvider =
    NotifierProvider<SavedVouchersNotifier, Set<String>>(
      SavedVouchersNotifier.new,
    );

/// Saved offers are kept for the current demo session, like the cart.
class SavedVouchersNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void toggle(String code) {
    final voucher = DemoVoucher.find(code);
    if (voucher == null) return;
    state = Set.unmodifiable({
      ...state.where((item) => item != voucher.code),
      if (!state.contains(voucher.code)) voucher.code,
    });
  }
}
