import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../reviews/presentation/providers/review_providers.dart';
import '../domain/filter_products.dart';
import '../domain/product.dart';
import 'product_detail_screen.dart';
import 'providers/catalog_providers.dart';
import 'widgets/catalog_search_field.dart';
import 'widgets/catalog_filter_sheet.dart';
import '../../cart/presentation/cart_screen.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import 'widgets/product_card.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  const ProductListScreen({
    super.key,
    this.title,
    this.categoryId,
    this.autofocusSearch = false,
    this.initialQuery = '',
  });

  final String? title;
  final String? categoryId;
  final bool autofocusSearch;
  final String initialQuery;

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  late final TextEditingController _searchController;
  String? _categoryId;
  ProductSort _sortOrder = ProductSort.popular;
  CatalogFilters _filters = const CatalogFilters();

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialQuery);
    _categoryId = widget.categoryId;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _showFilters() async {
    FocusScope.of(context).unfocus();
    final filters = await showCatalogFilterSheet(context, _filters);
    if (mounted && filters != null) {
      setState(() => _filters = filters);
    }
  }

  void _resetSearch() {
    _searchController.clear();
    setState(() {
      _categoryId = null;
      _filters = const CatalogFilters();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final products = ref.watch(productsProvider);
    final categories = ref.watch(categoriesProvider);
    final cartQuantity = ref.watch(cartProvider).totalQuantity;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? 'Khám phá sản phẩm'),
        actions: [
          IconButton(
            tooltip: 'Mở giỏ hàng',
            onPressed: () => Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const CartScreen())),
            icon: Badge.count(
              count: cartQuantity,
              maxCount: 99,
              isLabelVisible: cartQuantity > 0,
              child: const Icon(Icons.shopping_bag_outlined),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.contentMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: colors.surface,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                        child: CatalogSearchField(
                          controller: _searchController,
                          autofocus: widget.autofocusSearch,
                          categoryId: _categoryId,
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                      if (categories.asData case final data?)
                        SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            spacing: 8,
                            children: [
                              for (final category in [null, ...data.value])
                                _CatalogFilterChip(
                                  label: category?.name ?? 'Tất cả',
                                  selected: _categoryId == category?.id,
                                  onTap: () => setState(
                                    () => _categoryId = category?.id,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Tooltip(
                              message: 'Bộ lọc tìm kiếm',
                              child: OutlinedButton.icon(
                                onPressed: _showFilters,
                                style: _toolbarButtonStyle(
                                  context,
                                  active: _filters.count > 0,
                                ),
                                icon: const Icon(Icons.tune_rounded, size: 18),
                                label: Text(
                                  _filters.count == 0
                                      ? 'Bộ lọc'
                                      : 'Bộ lọc (${_filters.count})',
                                ),
                              ),
                            ),
                            _CatalogSortMenu(
                              value: _sortOrder,
                              onChanged: (sort) =>
                                  setState(() => _sortOrder = sort),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                    ],
                  ),
                ),
                Expanded(
                  child: products.when(
                    data: (allProducts) => _buildResults(context, allProducts),
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (_, _) => _ListingStatus(
                      icon: Icons.cloud_off_rounded,
                      title: 'Không tải được sản phẩm',
                      detail: 'Kiểm tra kết nối rồi thử lại.',
                      action: () => ref.invalidate(productsProvider),
                      actionLabel: 'Thử lại',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResults(BuildContext context, List<Product> allProducts) {
    final items = filterProducts(
      allProducts,
      ratingOverrides:
          _sortOrder == ProductSort.topRated || _filters.minimumRating > 0
          ? {
              for (final product in allProducts)
                if (ref.watch(productReviewSummaryProvider(product.id))
                    case final summary?)
                  product.id: summary.average,
            }
          : const {},
      query: _searchController.text,
      categoryId: _categoryId,
      sortOrder: _sortOrder,
      minimumPrice: _filters.minimumPrice,
      maximumPrice: _filters.maximumPrice,
      minimumRating: _filters.minimumRating,
      inStockOnly: _filters.inStockOnly,
    );
    if (items.isEmpty) {
      final canReset =
          _searchController.text.isNotEmpty ||
          _categoryId != null ||
          _filters.count > 0;
      return _ListingStatus(
        icon: Icons.search_off_rounded,
        title: 'Chưa tìm thấy sản phẩm',
        detail: 'Thử từ khóa, danh mục hoặc bộ lọc khác.',
        action: canReset ? _resetSearch : null,
        actionLabel: 'Xóa điều kiện tìm kiếm',
      );
    }
    final hasVariantFilter =
        _filters.minimumPrice != null ||
        _filters.maximumPrice != null ||
        _filters.inStockOnly;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Text(
            '${items.length} sản phẩm',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              itemCount: items.length,
              gridDelegate: ProductCard.gridDelegate(
                context,
                constraints.maxWidth - 32,
              ),
              itemBuilder: (context, index) {
                final product = items[index];
                final variant = hasVariantFilter
                    ? matchingProductVariant(
                        product,
                        minimumPrice: _filters.minimumPrice,
                        maximumPrice: _filters.maximumPrice,
                        inStockOnly: _filters.inStockOnly,
                      )
                    : null;
                return ProductCard(
                  product: product,
                  displayPrice: variant?.price,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ProductDetailScreen(
                        productId: product.id,
                        initialVariantId: variant?.id,
                        initialImageIndex: variant?.imageIndex ?? 0,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

ButtonStyle _toolbarButtonStyle(BuildContext context, {bool active = false}) {
  final colors = Theme.of(context).colorScheme;
  return OutlinedButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    minimumSize: const Size(48, 40),
    backgroundColor: active ? colors.primaryContainer : colors.surface,
    foregroundColor: active ? colors.onPrimaryContainer : colors.onSurface,
    side: BorderSide(color: active ? colors.primary : colors.outlineVariant),
  );
}

class _CatalogSortMenu extends StatelessWidget {
  const _CatalogSortMenu({required this.value, required this.onChanged});

  final ProductSort value;
  final ValueChanged<ProductSort> onChanged;

  static const labels = {
    ProductSort.popular: 'Phổ biến',
    ProductSort.priceAsc: 'Giá thấp đến cao',
    ProductSort.priceDesc: 'Giá cao đến thấp',
    ProductSort.topRated: 'Đánh giá tốt',
  };

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      for (final sort in ProductSort.values)
        MenuItemButton(
          leadingIcon: Icon(
            sort == value ? Icons.check_rounded : null,
            size: 18,
          ),
          onPressed: () => onChanged(sort),
          child: Text(labels[sort]!),
        ),
    ],
    builder: (context, controller, _) => OutlinedButton.icon(
      style: _toolbarButtonStyle(context),
      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
      iconAlignment: IconAlignment.end,
      onPressed: () {
        if (controller.isOpen) {
          controller.close();
        } else {
          controller.open();
        }
      },
      label: Text(labels[value]!),
    ),
  );
}

class _CatalogFilterChip extends StatelessWidget {
  const _CatalogFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      backgroundColor: colors.surface,
      selectedColor: colors.primaryContainer,
      surfaceTintColor: Colors.transparent,
      showCheckmark: false,
      side: BorderSide(
        color: selected ? colors.primary : colors.outlineVariant,
      ),
      labelStyle: theme.textTheme.labelLarge?.copyWith(
        color: selected ? colors.onPrimaryContainer : colors.onSurface,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
      ),
    );
  }
}

class _ListingStatus extends StatelessWidget {
  const _ListingStatus({
    required this.icon,
    required this.title,
    required this.detail,
    required this.actionLabel,
    this.action,
  });

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback? action;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 58, color: theme.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(detail, textAlign: TextAlign.center),
            if (action != null) ...[
              const SizedBox(height: 12),
              FilledButton.tonal(onPressed: action, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }
}
