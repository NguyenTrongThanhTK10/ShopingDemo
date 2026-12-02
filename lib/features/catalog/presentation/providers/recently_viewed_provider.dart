import 'package:flutter_riverpod/flutter_riverpod.dart';

final recentlyViewedProvider =
    NotifierProvider<RecentlyViewedNotifier, List<String>>(
      RecentlyViewedNotifier.new,
    );

class RecentlyViewedNotifier extends Notifier<List<String>> {
  static const _historyLimit = 12;

  @override
  List<String> build() => const [];

  void record(String productId) {
    if (state.firstOrNull == productId) return;

    state = List.unmodifiable([
      productId,
      ...state.where((id) => id != productId).take(_historyLimit - 1),
    ]);
  }

  void clear() => state = const [];
}
