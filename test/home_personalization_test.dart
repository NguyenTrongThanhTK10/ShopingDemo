import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopingdemo/features/cart/presentation/providers/cart_provider.dart';
import 'package:shopingdemo/features/catalog/data/datasources/mock_catalog_data_source.dart';
import 'package:shopingdemo/features/catalog/domain/product.dart';
import 'package:shopingdemo/features/catalog/presentation/providers/recently_viewed_provider.dart';
import 'package:shopingdemo/features/checkout/presentation/providers/cart_voucher_provider.dart';
import 'package:shopingdemo/features/home/domain/recommend_products.dart';
import 'package:shopingdemo/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:shopingdemo/main.dart';

void main() {
  final catalog = MockCatalogDataSource.products
      .map((product) => product.toEntity())
      .toList();

  test(
    'recommendations prioritize relevant categories and skip unavailable items',
    () {
      const unavailable = Product(
        id: 'sold-out-tech',
        name: 'Đã hết hàng',
        description: '',
        shopId: 'sample',
        shopName: 'Sample',
        categoryId: 'tech',
        price: 100000,
        rating: 5,
        soldCount: 10000,
        emoji: '',
        variants: [
          ProductVariant(id: 'sold-out', label: 'Mẫu', price: 100000, stock: 0),
        ],
      );

      final recommendations = recommendProducts(
        [...catalog, unavailable],
        recentIds: ['earbuds', 'lamp', 'removed-product'],
        favoriteIds: {'serum'},
      );

      expect(recommendations.map((product) => product.id), [
        'lip-tint',
        'keyboard',
        'camera',
        'plant',
      ]);
    },
  );

  testWidgets(
    'home remembers successful views across routes and clears history',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer.test();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const LumiMarketApp(),
        ),
      );
      await tester.pumpAndSettle();

      final recent = find.byKey(const ValueKey('home-recently-viewed'));
      final recommendations = find.byKey(
        const ValueKey('home-recommendations'),
      );
      expect(recent, findsNothing);
      expect(recommendations, findsNothing);

      await tester.tap(find.byTooltip('Tìm kiếm sản phẩm'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'tai nghe');
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(GridView),
          matching: find.text('Tai nghe không dây Melo Air'),
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(recentlyViewedProvider), ['earbuds']);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      final homeScroll = find
          .descendant(
            of: find.byKey(const ValueKey('home-feed')),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(recent, 150, scrollable: homeScroll);
      expect(
        find.descendant(
          of: recent,
          matching: find.text('Tai nghe không dây Melo Air'),
        ),
        findsOneWidget,
      );
      final keyboard = find.descendant(
        of: recommendations,
        matching: find.text('Bàn phím cơ Mini 68'),
      );
      await tester.scrollUntilVisible(keyboard, 150, scrollable: homeScroll);
      await tester.tap(keyboard);
      await tester.pumpAndSettle();
      expect(container.read(recentlyViewedProvider), ['keyboard', 'earbuds']);
      await tester.pageBack();
      await tester.pumpAndSettle();

      container.read(wishlistProvider.notifier).toggle('serum');
      await tester.pumpAndSettle();
      final clearHistory = find.text('Xóa lịch sử');
      await tester.scrollUntilVisible(
        clearHistory,
        -150,
        scrollable: homeScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(clearHistory);
      await tester.pumpAndSettle();
      expect(container.read(recentlyViewedProvider), isEmpty);
      expect(recent, findsNothing);
      await tester.scrollUntilVisible(
        recommendations,
        150,
        scrollable: homeScroll,
      );
      expect(
        find.descendant(
          of: recommendations,
          matching: find.text('Son tint màu hồng trà'),
        ),
        findsOneWidget,
      );
      expect(keyboard, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'offer banner updates for the selected cart on a narrow dark layout',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final container = ProviderContainer.test();
      final cart = container.read(cartProvider.notifier);
      final coffee = catalog.firstWhere((product) => product.id == 'coffee');
      final variant = coffee.variants.first;
      cart.add(coffee, variant);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const LumiMarketApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thêm 41.000\u00a0₫ để mở mã LUMI10'), findsOneWidget);

      cart.updateQuantity(variant.id, 2);
      await tester.pumpAndSettle();
      expect(find.text('Có thể giảm 31.800\u00a0₫'), findsOneWidget);
      container.read(cartVoucherProvider.notifier).apply('LUMI30');
      await tester.pumpAndSettle();
      expect(find.text('Đã giảm 30.000\u00a0₫'), findsOneWidget);
      expect(find.text('Mã LUMI30 trong giỏ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
