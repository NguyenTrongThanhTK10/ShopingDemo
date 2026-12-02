import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shopingdemo/app/theme/app_theme.dart';
import 'package:shopingdemo/features/cart/domain/cart_line.dart';
import 'package:shopingdemo/features/cart/presentation/cart_screen.dart';
import 'package:shopingdemo/features/cart/presentation/providers/cart_provider.dart';
import 'package:shopingdemo/features/catalog/data/datasources/mock_catalog_data_source.dart';
import 'package:shopingdemo/features/checkout/presentation/checkout_screen.dart';
import 'package:shopingdemo/features/checkout/presentation/providers/saved_vouchers_provider.dart';
import 'package:shopingdemo/features/checkout/presentation/vouchers_screen.dart';
import 'package:shopingdemo/features/orders/presentation/providers/orders_provider.dart';
import 'package:shopingdemo/features/payment/domain/payment_types.dart';
import 'package:shopingdemo/features/payment/presentation/providers/payment_preferences_provider.dart';
import 'package:shopingdemo/features/profile/domain/delivery_details.dart';
import 'package:shopingdemo/features/profile/presentation/providers/delivery_details_provider.dart';

Future<void> mount(
  WidgetTester tester,
  ProviderContainer container,
  Widget screen, {
  bool dark = false,
  double textScale = 1,
}) async {
  await tester.binding.setSurfaceSize(const Size(320, 844));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: dark ? AppTheme.dark : AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: screen,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> reveal(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    180,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  final product = MockCatalogDataSource.products.first.toEntity();

  test('saved codes normalize, ignore unknown offers, and toggle', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final saved = container.read(savedVouchersProvider.notifier);
    saved.toggle(' lumi10 ');
    saved.toggle('unknown');
    expect(container.read(savedVouchersProvider), {'LUMI10'});
    saved.toggle('LUMI30');
    expect(container.read(savedVouchersProvider), {'LUMI10', 'LUMI30'});
    saved.toggle('lumi10');
    expect(container.read(savedVouchersProvider), {'LUMI30'});
  });

  for (final dark in [false, true]) {
    testWidgets(
      'offers show progress, saved filters and empty states, dark=$dark',
      (tester) async {
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final serum = MockCatalogDataSource.products
            .firstWhere((p) => p.id == 'serum')
            .toEntity();
        container.read(cartProvider.notifier).add(serum, serum.variants.first);
        await mount(
          tester,
          container,
          const VouchersScreen(),
          dark: dark,
          textScale: 1.3,
        );
        expect(
          find.text('Tiền hàng đã chọn trong giỏ: 189.000 ₫'),
          findsOneWidget,
        );
        await tester.tap(find.text('Dùng được (0)'));
        await tester.pumpAndSettle();
        expect(
          find.text('Chưa có mã phù hợp với tiền hàng đã chọn'),
          findsOneWidget,
        );
        await tester.tap(find.text('Đã lưu (0)'));
        await tester.pumpAndSettle();
        expect(find.text('Bạn chưa lưu mã ưu đãi nào'), findsOneWidget);
        await tester.tap(find.text('Xem tất cả mã'));
        await tester.pumpAndSettle();
        await reveal(tester, find.text('Còn thiếu 11.000 ₫ tiền hàng'));
        expect(find.byType(LinearProgressIndicator), findsWidgets);
        final save = find.descendant(
          of: find.byKey(const ValueKey('voucher-LUMI10')),
          matching: find.text('Lưu mã'),
        );
        await reveal(tester, save);
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(container.read(savedVouchersProvider), {'LUMI10'});
        await tester.drag(find.byType(ListView).first, const Offset(0, 1000));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Đã lưu (1)'));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('voucher-LUMI10')), findsOneWidget);
        expect(find.byKey(const ValueKey('voucher-LUMI30')), findsNothing);
        await reveal(tester, find.text('Đã lưu mã'));
        await tester.tap(find.text('Đã lưu mã'));
        await tester.pumpAndSettle();
        expect(find.text('Bạn chưa lưu mã ưu đãi nào'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('voucher entry explains threshold and clears errors on editing', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await mount(tester, container, const VouchersScreen(subtotal: 189000));
    final input = find.byKey(const ValueKey('voucher-code-input'));
    await tester.enterText(input, 'lumi10');
    await tester.tap(find.byTooltip('Áp dụng mã'));
    await tester.pumpAndSettle();
    expect(
      find.text('Còn thiếu 11.000 ₫ tiền hàng để dùng mã này.'),
      findsOneWidget,
    );
    await tester.enterText(input, 'unknown');
    await tester.pumpAndSettle();
    expect(
      find.text('Còn thiếu 11.000 ₫ tiền hàng để dùng mã này.'),
      findsNothing,
    );
    await tester.tap(find.byTooltip('Áp dụng mã'));
    await tester.pumpAndSettle();
    expect(find.text('Mã ưu đãi không tồn tại.'), findsOneWidget);
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await reveal(tester, find.text('Chưa đủ điều kiện').first);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Chưa đủ điều kiện').first,
          )
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'cart recommendation is opt-in and carries savings into the order',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(cartProvider.notifier)
          .add(product, product.variants.first);
      container
          .read(preferredPaymentMethodProvider.notifier)
          .select(PaymentMethod.cod);
      container
          .read(deliveryDetailsProvider.notifier)
          .save(
            const DeliveryDetails(
              recipient: 'Nguyễn Lan',
              phone: '0900000000',
              address: '12 Nguyễn Huệ, TP HCM',
            ),
          );
      await mount(tester, container, const CartScreen());
      expect(find.text('359.100 ₫'), findsNothing);
      await reveal(tester, find.byKey(const ValueKey('apply-best-voucher')));
      await tester.tap(find.byKey(const ValueKey('apply-best-voucher')));
      await tester.pumpAndSettle();
      expect(find.text('359.100 ₫'), findsOneWidget);
      await tester.tap(find.text('Thanh toán'));
      await tester.pumpAndSettle();
      expect(find.text('359.100 ₫'), findsOneWidget);
      expect(find.text('Đã tiết kiệm 39.900 ₫'), findsOneWidget);
      await tester.tap(find.text('Đặt hàng (COD)'));
      await tester.pumpAndSettle();
      final order = container.read(ordersProvider).single;
      expect(order.voucherCode, 'LUMI10');
      expect(order.discount, 39900);
      expect(order.total, 359100);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('eligible offer applies to the cart and survives reopening it', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(cartProvider.notifier).add(product, product.variants.first);
    await mount(tester, container, const VouchersScreen());

    final firstOffer = find.byKey(const ValueKey('voucher-LUMI10'));
    final apply = find.descendant(
      of: firstOffer,
      matching: find.text('Áp dụng vào giỏ'),
    );
    await reveal(tester, apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();
    expect(find.byType(CartScreen), findsOneWidget);
    expect(find.text('Đã áp dụng LUMI10'), findsOneWidget);
    expect(find.text('359.100 ₫'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('Đang áp dụng LUMI10'), findsOneWidget);
    await tester.tap(find.byTooltip('Xem giỏ hàng'));
    await tester.pumpAndSettle();
    expect(find.text('359.100 ₫'), findsOneWidget);
    await tester.tap(find.text('Thanh toán'));
    await tester.pumpAndSettle();
    expect(find.text('Đã tiết kiệm 39.900 ₫'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'cart drops an ineligible code and does not silently reapply it',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final cart = container.read(cartProvider.notifier);
      cart.add(product, product.variants.first);
      await mount(tester, container, const CartScreen());
      await reveal(tester, find.byKey(const ValueKey('apply-best-voucher')));
      await tester.tap(find.byKey(const ValueKey('apply-best-voucher')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Bỏ mã ưu đãi'), findsOneWidget);
      cart.selectAll(false);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Bỏ mã ưu đãi'), findsNothing);
      expect(find.text('0 ₫'), findsOneWidget);
      cart.selectAll(true);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Bỏ mã ưu đãi'), findsNothing);
      expect(find.text('359.100 ₫'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'buy-now recommendation uses checkout snapshot and supports removal',
    (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      container
          .read(cartProvider.notifier)
          .add(product, product.variants.first, quantity: 3);
      final serum = MockCatalogDataSource.products
          .firstWhere((p) => p.id == 'serum')
          .toEntity();
      await mount(
        tester,
        container,
        CheckoutScreen(
          buyNowItems: [
            CartLine(product: serum, variant: serum.variants.last, quantity: 1),
          ],
          initialVoucherCode: 'lumi30',
        ),
        dark: true,
      );
      await reveal(tester, find.text('Chọn mã ưu đãi'));
      expect(find.text('Có thể giảm 26.900 ₫ với LUMI10'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('apply-best-voucher')));
      await tester.pumpAndSettle();
      expect(find.text('Đã tiết kiệm 26.900 ₫'), findsOneWidget);
      await tester.tap(find.byTooltip('Bỏ mã ưu đãi'));
      await tester.pumpAndSettle();
      expect(find.text('Đã tiết kiệm 26.900 ₫'), findsNothing);
      expect(container.read(cartProvider).totalQuantity, 3);
      expect(tester.takeException(), isNull);
    },
  );
}
