import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/utils/money_formatter.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../catalog/domain/category.dart';
import '../../catalog/domain/product.dart';
import '../../catalog/presentation/product_detail_screen.dart';
import '../../catalog/presentation/product_list_screen.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../catalog/presentation/widgets/category_icon.dart';
import '../../catalog/presentation/widgets/product_card.dart';
import '../../chat/presentation/chat_inbox_screen.dart';
import '../../voice_search/presentation/widgets/voice_search_button.dart';
import '../../checkout/presentation/vouchers_screen.dart';
import '../../checkout/domain/checkout_quote.dart';
import '../../orders/presentation/orders_screen.dart';
import '../../wishlist/presentation/wishlist_screen.dart';
import '../../profile/presentation/providers/delivery_details_provider.dart';
import '../../profile/presentation/delivery_details_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onOpenCart});

  final VoidCallback onOpenCart;

  void _openListing(
    BuildContext context, {
    String? title,
    String? categoryId,
    bool search = false,
    String initialQuery = '',
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductListScreen(
          title: title,
          categoryId: categoryId,
          autofocusSearch: search,
          initialQuery: initialQuery,
        ),
      ),
    );
  }

  void _openProduct(BuildContext context, Product product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(productId: product.id),
      ),
    );
  }

  void _openChatInbox(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const ChatInboxScreen()));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider);
    final products = ref.watch(productsProvider);
    final cart = ref.watch(cartProvider);
    final bestVoucher = DemoVoucher.bestFor(cart.selectedSubtotal);

    return SafeArea(
      child: ColoredBox(
        color: theme.scaffoldBackgroundColor,
        child: Column(
          children: [
            _HomeSearchHeader(
              cartCount: cart.totalQuantity,
              onSearch: () => _openListing(context, search: true),
              onOpenChat: () => _openChatInbox(context),
              onOpenCart: onOpenCart,
              onVoiceSearch: (query) =>
                  _openListing(context, initialQuery: query),
            ),
            Expanded(
              child: ListView(
                key: const ValueKey('home-feed'),
                padding: const EdgeInsets.only(bottom: 28),
                children: [
                  Material(
                    color: theme.colorScheme.surface,
                    child: InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const DeliveryDetailsScreen(),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                ref.watch(deliveryDetailsProvider)?.address ??
                                    'Chọn địa chỉ nhận hàng',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                            const Icon(Icons.chevron_right, size: 16),
                          ],
                        ),
                      ),
                    ),
                  ),
                  _HeroBanner(
                    saving:
                        bestVoucher?.discountFor(cart.selectedSubtotal) ?? 0,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const VouchersScreen(),
                      ),
                    ),
                  ),
                  _ShoppingBenefits(
                    onVouchers: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const VouchersScreen(),
                      ),
                    ),
                    onOrders: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const OrdersScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 1),
                  Container(
                    color: theme.colorScheme.surface,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                    child: Row(
                      children: [
                        _QuickAction(
                          icon: Icons.bolt_rounded,
                          label: 'Săn deal',
                          color: const Color(0xFFFFEEE8),
                          onTap: () => _openListing(context),
                        ),
                        _QuickAction(
                          icon: Icons.forum_outlined,
                          label: 'Chat với shop',
                          color: const Color(0xFFFFF3DD),
                          onTap: () => _openChatInbox(context),
                        ),
                        _QuickAction(
                          icon: Icons.favorite_border_rounded,
                          label: 'Yêu thích',
                          color: const Color(0xFFE9F5F1),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const WishlistScreen(),
                            ),
                          ),
                        ),
                        _QuickAction(
                          icon: Icons.grid_view_rounded,
                          label: 'Danh mục',
                          color: const Color(0xFFEDF0FF),
                          onTap: () => _openListing(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SectionHeading(
                    title: 'Danh mục nổi bật',
                    action: 'Xem tất cả',
                    onAction: () => _openListing(context),
                  ),
                  const SizedBox(height: 4),
                  categories.when(
                    data: (items) => items.isEmpty
                        ? const _InlineMessage(message: 'Chưa có danh mục nào.')
                        : Container(
                            color: theme.colorScheme.surface,
                            height: 96,
                            padding: const EdgeInsets.only(top: 8),
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 12),
                              itemBuilder: (context, index) =>
                                  _CategoryShortcut(
                                    category: items[index],
                                    onTap: () => _openListing(
                                      context,
                                      title: items[index].name,
                                      categoryId: items[index].id,
                                    ),
                                  ),
                            ),
                          ),
                    loading: () => const _LoadingStrip(),
                    error: (_, _) => _InlineMessage(
                      message: 'Không tải được danh mục.',
                      onRetry: () => ref.invalidate(categoriesProvider),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _SaleHeading(
                    onTap: () => _openListing(context, title: 'Được yêu thích'),
                  ),
                  products.when(
                    data: (items) => items.isEmpty
                        ? const _InlineMessage(
                            message: 'Sản phẩm sẽ sớm xuất hiện.',
                          )
                        : SizedBox(
                            key: const ValueKey('home-featured-products'),
                            height: 272,
                            child: ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              scrollDirection: Axis.horizontal,
                              itemCount: items.length > 6 ? 6 : items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 6),
                              itemBuilder: (context, index) => SizedBox(
                                width: 152,
                                child: ProductCard(
                                  product: items[index],
                                  compact: true,
                                  onTap: () =>
                                      _openProduct(context, items[index]),
                                ),
                              ),
                            ),
                          ),
                    loading: () => const _LoadingStrip(height: 266),
                    error: (_, _) => _InlineMessage(
                      message: 'Không tải được sản phẩm.',
                      onRetry: () => ref.invalidate(productsProvider),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: theme.colorScheme.surface,
                    child: InkWell(
                      onTap: () => _openListing(context),
                      child: Container(
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        decoration: const BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: AppColors.coral,
                              width: 3,
                            ),
                          ),
                        ),
                        child: Text(
                          'GỢI Ý HÔM NAY',
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  products.when(
                    data: (items) => items.isEmpty
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final columns = (constraints.maxWidth / 180)
                                    .floor()
                                    .clamp(2, 6);
                                return GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: items.length,
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: columns,
                                        mainAxisSpacing: 6,
                                        crossAxisSpacing: 6,
                                        childAspectRatio: .60,
                                      ),
                                  itemBuilder: (context, index) => ProductCard(
                                    product: items[index],
                                    compact: true,
                                    onTap: () =>
                                        _openProduct(context, items[index]),
                                  ),
                                );
                              },
                            ),
                          ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, _) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ),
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
    final headerColor = theme.brightness == Brightness.dark
        ? AppColors.profileHeaderDark
        : AppColors.profileHeaderLight;
    return Material(
      key: const ValueKey('home-search-header'),
      color: headerColor,
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: Tooltip(
                message: 'Tìm kiếm sản phẩm',
                child: Material(
                  key: const ValueKey('home-search'),
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(4),
                  child: InkWell(
                    onTap: onSearch,
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      height: 44,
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
                                'Săn deal giá tốt hôm nay',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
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
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Mở giỏ hàng',
              onPressed: onOpenCart,
              color: Colors.white,
              constraints: const BoxConstraints.tightFor(width: 48, height: 48),
              icon: Badge(
                isLabelVisible: cartCount > 0,
                label: Text(cartCount > 99 ? '99+' : '$cartCount'),
                backgroundColor: colors.surface,
                textColor: colors.primary,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Mở lịch sử chat',
              onPressed: onOpenChat,
              style: IconButton.styleFrom(
                foregroundColor: Colors.white,
                fixedSize: const Size(44, 44),
                padding: EdgeInsets.zero,
              ),
              icon: const Icon(Icons.chat_bubble_outline_rounded, size: 25),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBanner extends StatelessWidget {
  const _HeroBanner({required this.onTap, required this.saving});
  final VoidCallback onTap;
  final int saving;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.coral,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFF7337), Color(0xFFEE4D2D), Color(0xFFD92D24)],
            ),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                child: Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'LUMI MARKET',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'SĂN DEAL HỜI\nMUA GÌ CŨNG RẺ',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                height: 1.12,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            saving > 0
                                ? 'Giỏ hàng có thể giảm ${formatVnd(saving)}'
                                : 'Voucher mỗi ngày • Thỏa thích mua sắm',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEEBB),
                              borderRadius: BorderRadius.circular(3),
                            ),
                            child: const Text(
                              'SĂN VOUCHER NGAY  ›',
                              style: TextStyle(
                                color: Color(0xFFA83414),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 4,
                      child: Transform.rotate(
                        angle: -.06,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x402F1000),
                                blurRadius: 16,
                                offset: Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: Image.asset(
                                  'assets/products/earbuds.jpg',
                                  height: 108,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'DEAL ĐÁNG SĂN',
                                style: TextStyle(
                                  color: AppColors.coral,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 4),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShoppingBenefits extends StatelessWidget {
  const _ShoppingBenefits({required this.onVouchers, required this.onOrders});
  final VoidCallback onVouchers;
  final VoidCallback onOrders;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _benefit(
                context,
                Icons.confirmation_number_outlined,
                'Kho voucher',
                'Lưu mã, mua giá tốt',
                onVouchers,
              ),
            ),
            VerticalDivider(
              width: 1,
              indent: 12,
              endIndent: 12,
              color: colors.outlineVariant,
            ),
            Expanded(
              child: _benefit(
                context,
                Icons.local_shipping_outlined,
                'Đơn mua',
                'Theo dõi giao hàng',
                onOrders,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _benefit(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 24),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _SaleHeading extends StatelessWidget {
  const _SaleHeading({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 4, 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'DEAL CHỚP NHOÁNG',
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 18,
                      fontStyle: FontStyle.italic,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text('Được yêu thích', style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            TextButton(
              onPressed: onTap,
              child: const Text('Xem tất cả ›', style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: theme.colorScheme.primary, size: 27),
            ),
            const SizedBox(height: 7),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryShortcut extends StatelessWidget {
  const _CategoryShortcut({required this.category, required this.onTap});

  final Category category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 72,
        child: Column(
          children: [
            Container(
              height: 56,
              width: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: CategoryIcon(categoryId: category.id, size: 25),
            ),
            const SizedBox(height: 7),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.title,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      color: theme.colorScheme.surface,
      padding: const EdgeInsets.only(left: 12, right: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          TextButton(onPressed: onAction, child: Text(action)),
        ],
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
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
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
  const _LoadingStrip({this.height = 108});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: const Center(child: CircularProgressIndicator()),
  );
}
