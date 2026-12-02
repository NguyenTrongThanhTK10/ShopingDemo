import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/filter_products.dart';
import '../../catalog/domain/product.dart';
import '../../catalog/presentation/categories_screen.dart';
import '../../catalog/presentation/product_detail_screen.dart';
import '../../catalog/presentation/product_list_screen.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../catalog/presentation/providers/recently_viewed_provider.dart';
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
import '../../wishlist/presentation/providers/wishlist_provider.dart';
import '../../wishlist/presentation/wishlist_screen.dart';
import '../domain/recommend_products.dart';
import 'widgets/home_offer_banner.dart';
import 'widgets/home_product_strips.dart';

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
    final recentIds = ref.watch(recentlyViewedProvider);
    final favoriteIds = ref.watch(wishlistProvider);
    final appliedVoucher = DemoVoucher.find(
      ref.watch(cartVoucherProvider) ?? '',
    );
    final productItems = products.value ?? const <Product>[];
    final productsById = {
      for (final product in productItems) product.id: product,
    };
    final recentlyViewed = [for (final id in recentIds) ?productsById[id]];
    final recommendations = recommendProducts(
      productItems,
      recentIds: recentIds,
      favoriteIds: favoriteIds,
    ).take(6).toList();
    final recommendedIds = {for (final product in recommendations) product.id};
    final discoveryProducts = productItems
        .where((product) => !recommendedIds.contains(product.id))
        .toList();
    final featuredIds = filterProducts(discoveryProducts)
        .take(6)
        .map((product) => product.id)
        .toSet();
    final featured = discoveryProducts
        .where((product) => featuredIds.contains(product.id))
        .toList();
    final moreProducts = discoveryProducts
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
                            const SizedBox(height: 12),
                            HomeOfferBanner(
                              subtotal: cart.selectedSubtotal,
                              appliedVoucher: appliedVoucher,
                              onOpen: openVouchers,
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
                      if (recentlyViewed.isNotEmpty) ...[
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),
                        SliverToBoxAdapter(
                          child: _SectionHeading(
                            title: 'Đã xem gần đây',
                            icon: Icons.history_rounded,
                            actionLabel: 'Xóa lịch sử',
                            actionIcon: Icons.delete_outline_rounded,
                            onAction: () => ref
                                .read(recentlyViewedProvider.notifier)
                                .clear(),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: RecentlyViewedStrip(
                            key: const ValueKey('home-recently-viewed'),
                            products: recentlyViewed,
                            onSelect: (product) =>
                                _openProduct(context, product),
                          ),
                        ),
                      ],
                      if (recommendations.isNotEmpty) ...[
                        const SliverToBoxAdapter(child: SizedBox(height: 20)),
                        const SliverToBoxAdapter(
                          child: _SectionHeading(
                            title: 'Gợi ý cho bạn',
                            description: 'Cùng danh mục với sản phẩm bạn đã xem hoặc yêu thích.',
                            icon: Icons.auto_awesome_outlined,
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: HomeProductStrip(
                            key: const ValueKey('home-recommendations'),
                            products: recommendations,
                            onSelect: (product) =>
                                _openProduct(context, product),
                          ),
                        ),
                      ],
                      const SliverToBoxAdapter(child: SizedBox(height: 20)),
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
                              : HomeProductStrip(
                                  key: const ValueKey('home-featured-products'),
                                  products: featured,
                                  onSelect: (product) =>
                                      _openProduct(context, product),
                                ),
                          loading: () => _LoadingStrip(
                            height: ProductCard.gridItemHeight(
                              context,
                              HomeProductStrip.cardWidth,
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
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: Row(
        spacing: AppSpacing.sm,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: colors.primary,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(
              Icons.shopping_bag_rounded,
              color: colors.onPrimary,
              size: 24,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Lumi Market',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 4,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 17,
                          color: colors.primary,
                        ),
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
          ),
        ],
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
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (icon, label, fill, ink, onTap) in shortcuts)
              Expanded(
                child: InkWell(
                  onTap: onTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xxs,
                      vertical: AppSpacing.sm,
                    ),
                    child: Column(
                      spacing: 6,
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: fill,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                          ),
                          child: Icon(icon, size: 22, color: ink),
                        ),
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
          ],
        ),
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
    const gap = AppSpacing.xs;
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth - AppSpacing.md * 2;
        final categoryWidth = ((availableWidth + gap) / categories.length - gap)
            .clamp(75.0, 180.0);
        return SizedBox(
          height: 62 + labelHeight * 2,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: gap),
            itemBuilder: (context, index) {
              final category = categories[index];
              return SizedBox(
                width: categoryWidth,
                child: Card(
                  color: colors.surface,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  child: InkWell(
                    onTap: () => onSelect(category),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xs),
                      child: Column(
                        spacing: 6,
                        children: [
                          Container(
                            height: 40,
                            width: 40,
                            decoration: BoxDecoration(
                              color: colors.secondaryContainer,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: CategoryIcon(
                              categoryId: category.id,
                              size: 22,
                            ),
                          ),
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
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    this.description,
    this.icon,
    this.onAction,
    this.actionLabel = 'Xem tất cả',
    this.actionIcon = Icons.arrow_forward_rounded,
  });

  final String title;
  final String? description;
  final IconData? icon;
  final VoidCallback? onAction;
  final String actionLabel;
  final IconData actionIcon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Row(
                      spacing: 8,
                      children: [
                        if (icon case final leading?)
                          Icon(
                            leading,
                            size: 21,
                            color: theme.colorScheme.primary,
                          ),
                        Flexible(
                          child: Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: theme.textTheme.titleLarge,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (description case final detail?)
                      Text(detail, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (onAction != null)
                if (compact)
                  IconButton.filledTonal(
                    tooltip: actionLabel,
                    onPressed: onAction,
                    icon: Icon(actionIcon, size: 18),
                  )
                else
                  TextButton.icon(
                    onPressed: onAction,
                    icon: Icon(actionIcon, size: 15),
                    iconAlignment: IconAlignment.end,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    label: Text(
                      actionLabel,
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
