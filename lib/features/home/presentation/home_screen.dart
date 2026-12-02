import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/utils/money_formatter.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/filter_products.dart';
import '../../catalog/domain/product.dart';
import '../../catalog/presentation/categories_screen.dart';
import '../../catalog/presentation/product_detail_screen.dart';
import '../../catalog/presentation/product_list_screen.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../catalog/presentation/widgets/category_icon.dart';
import '../../catalog/presentation/widgets/product_card.dart';
import '../../chat/presentation/chat_inbox_screen.dart';
import '../../checkout/domain/checkout_quote.dart';
import '../../checkout/presentation/providers/cart_voucher_provider.dart';
import '../../checkout/presentation/vouchers_screen.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../profile/presentation/delivery_details_screen.dart';
import '../../profile/presentation/providers/delivery_details_provider.dart';
import '../../voice_search/presentation/widgets/voice_search_button.dart';
import '../../wishlist/presentation/wishlist_screen.dart';

const _featuredCardWidth = 164.0;

class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    required this.onOpenCart,
    this.onOpenCategories,
  });

  final VoidCallback onOpenCart;
  final VoidCallback? onOpenCategories;

  void _openPage(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  void _openProduct(BuildContext context, Product product) {
    _openPage(context, ProductDetailScreen(productId: product.id));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider);
    final cart = ref.watch(cartProvider);
    final subtotal = cart.selectedSubtotal;
    final appliedVoucher = DemoVoucher.find(
      ref.watch(cartVoucherProvider) ?? '',
    );
    final bestVoucher = appliedVoucher ?? DemoVoucher.bestFor(subtotal);
    final nextVoucher = DemoVoucher.nextToUnlock(subtotal);
    final productItems = products.asData?.value ?? const <Product>[];
    final featuredIds = filterProducts(productItems)
        .take(6)
        .map((product) => product.id)
        .toSet();
    final featured = productItems
        .where((product) => featuredIds.contains(product.id))
        .toList();
    final moreProducts = productItems
        .where((product) => !featuredIds.contains(product.id))
        .toList();

    void openVouchers() => _openPage(context, const VouchersScreen());
    void openCategories() {
      final selectCategories = onOpenCategories;
      if (selectCategories != null) {
        selectCategories();
      } else {
        _openPage(
          context,
          const Scaffold(body: CategoriesScreen(showBackButton: true)),
        );
      }
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          _HomeSearchHeader(
            cartCount: cart.totalQuantity,
            onSearch: () => _openPage(
              context,
              const ProductListScreen(autofocusSearch: true),
            ),
            onOpenChat: () => _openPage(context, const ChatInboxScreen()),
            onOpenCart: onOpenCart,
            onVoiceSearch: (query) =>
                _openPage(context, ProductListScreen(initialQuery: query)),
          ),
          Expanded(
            child: ColoredBox(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppBreakpoints.contentMaxWidth,
                  ),
                  child: CustomScrollView(
                    key: const ValueKey('home-feed'),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        sliver: SliverList.list(
                          children: [
                            _StoreHeader(
                              address: ref
                                  .watch(deliveryDetailsProvider)
                                  ?.address,
                              onTap: () => _openPage(
                                context,
                                const DeliveryDetailsScreen(),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _HeroBanner(
                              saving: bestVoucher?.discountFor(subtotal) ?? 0,
                              appliedCode: appliedVoucher?.code,
                              nextVoucher: nextVoucher,
                              onTap: openVouchers,
                            ),
                            const SizedBox(height: 16),
                            _ShoppingShortcuts(
                              onVouchers: openVouchers,
                              onOrders: () =>
                                  _openPage(context, const OrdersScreen()),
                              onWishlist: () =>
                                  _openPage(context, const WishlistScreen()),
                              onCategories: openCategories,
                            ),
                          ],
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: _SectionHeading(
                          title: 'Danh mục nổi bật',
                          onAction: openCategories,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: categories.when(
                          data: (items) => items.isEmpty
                              ? const _InlineMessage(
                                  message: 'Chưa có danh mục nào.',
                                )
                              : _CategoryStrip(
                                  categories: items,
                                  onSelect: (category) => _openPage(
                                    context,
                                    ProductListScreen(
                                      title: category.name,
                                      categoryId: category.id,
                                    ),
                                  ),
                                ),
                          loading: () => const _LoadingStrip(),
                          error: (_, _) => _InlineMessage(
                            message: 'Không tải được danh mục.',
                            onRetry: () => ref.invalidate(categoriesProvider),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 14)),
                      SliverToBoxAdapter(
                        child: _SectionHeading(
                          title: 'Được yêu thích',
                          onAction: () => _openPage(
                            context,
                            const ProductListScreen(title: 'Được yêu thích'),
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: products.when(
                          data: (_) => featured.isEmpty
                              ? const _InlineMessage(
                                  message: 'Chưa có sản phẩm.',
                                )
                              : SizedBox(
                                  height: ProductCard.gridItemHeight(
                                    context,
                                    _featuredCardWidth,
                                  ),
                                  child: ListView.separated(
                                    key: const ValueKey(
                                      'home-featured-products',
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                    scrollDirection: Axis.horizontal,
                                    itemCount: featured.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(width: 12),
                                    itemBuilder: (context, index) => SizedBox(
                                      width: _featuredCardWidth,
                                      child: ProductCard(
                                        product: featured[index],
                                        compact: true,
                                        onTap: () => _openProduct(
                                          context,
                                          featured[index],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                          loading: () => _LoadingStrip(
                            height: ProductCard.gridItemHeight(
                              context,
                              _featuredCardWidth,
                            ),
                          ),
                          error: (_, _) => _InlineMessage(
                            message: 'Không tải được sản phẩm.',
                            onRetry: () => ref.invalidate(productsProvider),
                          ),
                        ),
                      ),
                      if (moreProducts.isNotEmpty) ...[
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),
                        SliverToBoxAdapter(
                          child: _SectionHeading(
                            title: 'Khám phá thêm',
                            onAction: () =>
                                _openPage(context, const ProductListScreen()),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          sliver: SliverLayoutBuilder(
                            builder: (context, constraints) =>
                                SliverGrid.builder(
                                  gridDelegate: ProductCard.gridDelegate(
                                    context,
                                    constraints.crossAxisExtent,
                                  ),
                                  itemCount: moreProducts.length,
                                  itemBuilder: (context, index) => ProductCard(
                                    product: moreProducts[index],
                                    compact: true,
                                    onTap: () => _openProduct(
                                      context,
                                      moreProducts[index],
                                    ),
                                  ),
                                ),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 24)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeSearchHeader extends StatelessWidget {
  const _HomeSearchHeader({
    required this.cartCount,
    required this.onSearch,
    required this.onOpenChat,
    required this.onOpenCart,
    required this.onVoiceSearch,
  });

  final int cartCount;
  final VoidCallback onSearch;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenCart;
  final ValueChanged<String> onVoiceSearch;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      key: const ValueKey('home-search-header'),
      color: colors.surface,
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppBreakpoints.contentMaxWidth,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 7, 12, 7),
            child: Row(
              children: [
                Expanded(
                  child: Material(
                    key: const ValueKey('home-search'),
                    color: colors.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      side: BorderSide(color: colors.outlineVariant),
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Row(
                      children: [
                        Expanded(
                          child: Tooltip(
                            message: 'Tìm kiếm sản phẩm',
                            child: InkWell(
                              onTap: onSearch,
                              child: SizedBox(
                                height: 46,
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 12),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.search_rounded,
                                        size: 21,
                                        color: colors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Tìm kiếm',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: colors.onSurfaceVariant,
                                              ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        VoiceSearchButton(
                          onSearch: onVoiceSearch,
                          compact: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Mở giỏ hàng',
                  onPressed: onOpenCart,
                  style: IconButton.styleFrom(
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.onPrimaryContainer,
                  ),
                  icon: Badge.count(
                    count: cartCount,
                    maxCount: 99,
                    isLabelVisible: cartCount > 0,
                    child: const Icon(Icons.shopping_bag_outlined),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton.filledTonal(
                  tooltip: 'Mở lịch sử chat',
                  onPressed: onOpenChat,
                  style: IconButton.styleFrom(
                    backgroundColor: colors.surfaceContainerLow,
                    foregroundColor: colors.onSurface,
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StoreHeader extends StatelessWidget {
  const _StoreHeader({required this.address, required this.onTap});

  final String? address;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text('Lumi Market', style: theme.textTheme.headlineLarge),
          ),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 19,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      address == null
                          ? 'Chọn địa chỉ nhận hàng'
                          : 'Giao đến $address',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    Icons.expand_more_rounded,
                    size: 17,
                    color: colors.onSurfaceVariant,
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

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({
    required this.onTap,
    required this.saving,
    required this.appliedCode,
    required this.nextVoucher,
  });

  final VoidCallback onTap;
  final int saving;
  final String? appliedCode;
  final DemoVoucher? nextVoucher;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final foreground = dark ? const Color(0xFFFFE3D4) : const Color(0xFF57291D);
    final background = dark ? const Color(0xFF39262A) : const Color(0xFFFFE8DA);
    final accent = dark ? const Color(0xFF614035) : const Color(0xFFF2C5AF);
    final frame = dark ? const Color(0xFF855D4F) : const Color(0xFFFFF2E9);
    final colors = theme.colorScheme;
    final subtitle = saving > 0
        ? appliedCode == null
              ? 'Theo sản phẩm đã chọn'
              : 'Mã $appliedCode trong giỏ'
        : nextVoucher == null
        ? null
        : 'Từ đơn ${formatVnd(nextVoucher!.minimumSpend).replaceAll(' ₫', '\u00a0₫')}';

    return Material(
      borderRadius: BorderRadius.circular(AppRadius.xl + 4),
      color: background,
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [background, accent]),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scaledBody = MediaQuery.textScalerOf(context).scale(14);
            final wide = constraints.maxWidth >= 640;
            final photoFraction = scaledBody > 16.8 && !wide ? .36 : .45;
            final photoWidth = (constraints.maxWidth * photoFraction).clamp(
              0.0,
              440.0,
            );
            final showPhoto = constraints.maxWidth >= 265 && scaledBody <= 22;
            final portrait = BorderRadius.circular(88);
            return Stack(
              children: [
                if (showPhoto)
                  Positioned(
                    right: 12,
                    top: 12,
                    bottom: 12,
                    width: photoWidth - 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: frame,
                        borderRadius: portrait,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: ClipRRect(
                          borderRadius: portrait,
                          child: Image.asset(
                            'assets/products/earbuds.jpg',
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: wide ? 190 : 176),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      wide ? 32 : 18,
                      18,
                      showPhoto ? photoWidth + 12 : 18,
                      18,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          saving > 0
                              ? '${appliedCode == null ? 'Có thể giảm' : 'Đã giảm'}${wide ? ' ' : '\n'}${formatVnd(saving).replaceAll(' ₫', '\u00a0₫')}'
                              : wide
                              ? 'Ưu đãi mua sắm'
                              : 'Ưu đãi\nmua sắm',
                          style:
                              (wide
                                      ? theme.textTheme.headlineLarge
                                      : theme.textTheme.headlineMedium)
                                  ?.copyWith(
                                    color: foreground,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -.6,
                                    height: 1.1,
                                  ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: foreground,
                            ),
                          ),
                        ],
                        const SizedBox(height: 12),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: colors.primary,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    'Xem voucher',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(color: colors.onPrimary),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 15,
                                  color: colors.onPrimary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(onTap: onTap),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ShoppingShortcuts extends StatelessWidget {
  const _ShoppingShortcuts({
    required this.onVouchers,
    required this.onOrders,
    required this.onWishlist,
    required this.onCategories,
  });

  final VoidCallback onVouchers;
  final VoidCallback onOrders;
  final VoidCallback onWishlist;
  final VoidCallback onCategories;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final shortcuts = [
      (
        Icons.confirmation_number_outlined,
        'Ưu đãi',
        colors.primaryContainer,
        colors.onPrimaryContainer,
        onVouchers,
      ),
      (
        Icons.local_shipping_outlined,
        'Đơn mua',
        colors.secondaryContainer,
        colors.onSecondaryContainer,
        onOrders,
      ),
      (
        Icons.favorite_border_rounded,
        'Yêu thích',
        colors.primaryContainer,
        colors.onPrimaryContainer,
        onWishlist,
      ),
      (
        Icons.grid_view_rounded,
        'Danh mục',
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
        onCategories,
      ),
    ];
    return IntrinsicHeight(
      child: Row(
        spacing: 7,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (icon, label, fill, ink, onTap) in shortcuts)
            Expanded(
              child: Card(
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  side: BorderSide(color: colors.outlineVariant),
                ),
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: fill,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                          child: Icon(icon, size: 22, color: ink),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.categories, required this.onSelect});

  final List<Category> categories;
  final ValueChanged<Category> onSelect;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final labelHeight = MediaQuery.textScalerOf(context).scale(12) * 1.3;
    return SizedBox(
      height: 58 + labelHeight * 2,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = categories[index];
          return Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => onSelect(category),
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: SizedBox(
                width: 72,
                child: Column(
                  children: [
                    Container(
                      height: 50,
                      width: 54,
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: CategoryIcon(categoryId: category.id, size: 24),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.onAction});

  final String title;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const action = 'Xem tất cả';
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 10, 5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact =
              constraints.maxWidth < 340 &&
              MediaQuery.textScalerOf(context).scale(14) > 16.8;
          return Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(title, style: theme.textTheme.titleLarge),
                ),
              ),
              if (compact)
                IconButton.filledTonal(
                  tooltip: action,
                  onPressed: onAction,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                )
              else
                TextButton.icon(
                  onPressed: onAction,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 15),
                  iconAlignment: IconAlignment.end,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  label: Text(
                    action,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _InlineMessage extends StatelessWidget {
  const _InlineMessage({required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      children: [
        Expanded(child: Text(message)),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: const Text('Thử lại')),
      ],
    ),
  );
}

class _LoadingStrip extends StatelessWidget {
  const _LoadingStrip({this.height = 92});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: const Center(child: CircularProgressIndicator()),
  );
}
