import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../domain/category.dart';
import 'product_list_screen.dart';
import 'providers/catalog_providers.dart';
import 'widgets/category_icon.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key, this.showBackButton = false});

  final bool showBackButton;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final categories = ref.watch(categoriesProvider);

    void openCatalog() => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const ProductListScreen()));

    return ColoredBox(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppBreakpoints.contentMaxWidth,
            ),
            child: CustomScrollView(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (showBackButton) const BackButton(),
                        Semantics(
                          header: true,
                          child: Text(
                            'Khám phá danh mục',
                            key: const ValueKey('categories-header'),
                            style: theme.textTheme.headlineMedium,
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: openCatalog,
                          icon: const Icon(Icons.search_rounded, size: 20),
                          label: const Text('Xem tất cả sản phẩm'),
                        ),
                      ],
                    ),
                  ),
                ),
                categories.when(
                  data: (items) => items.isEmpty
                      ? const SliverFillRemaining(
                          hasScrollBody: false,
                          child: _StatusView(
                            icon: Icons.category_outlined,
                            message: 'Chưa có danh mục nào.',
                          ),
                        )
                      : SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                          sliver: SliverGrid.builder(
                            itemCount: items.length,
                            gridDelegate:
                                SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 250,
                                  mainAxisSpacing: 12,
                                  crossAxisSpacing: 12,
                                  mainAxisExtent:
                                      150 +
                                      MediaQuery.textScalerOf(context)
                                              .scale(15) *
                                          2,
                                ),
                            itemBuilder: (context, index) =>
                                _CategoryTile(category: items[index]),
                          ),
                        ),
                  loading: () => const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (_, _) => SliverFillRemaining(
                    hasScrollBody: false,
                    child: _StatusView(
                      icon: Icons.cloud_off_outlined,
                      message: 'Không tải được danh mục.',
                      onRetry: () => ref.invalidate(categoriesProvider),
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
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category});

  final Category category;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ProductListScreen(
              title: category.name,
              categoryId: category.id,
            ),
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(_categoryImage(category.id), fit: BoxFit.cover),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: colors.surface.withValues(alpha: .94),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: CategoryIcon(categoryId: category.id, size: 18),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      category.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: colors.primary,
                    size: 17,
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

String _categoryImage(String id) => switch (id) {
  'tech' => 'assets/products/earbuds.jpg',
  'fashion' => 'assets/products/linen-shirt.jpg',
  'beauty' => 'assets/products/serum.jpg',
  'home' => 'assets/products/lamp.jpg',
  'lifestyle' => 'assets/products/tumbler.jpg',
  _ => 'assets/products/coffee.jpg',
};

class _StatusView extends StatelessWidget {
  const _StatusView({required this.icon, required this.message, this.onRetry});

  final IconData icon;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 52, color: colors.primary),
          const SizedBox(height: 12),
          Text(message),
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TextButton(onPressed: onRetry, child: const Text('Thử lại')),
          ],
        ],
      ),
    );
  }
}
