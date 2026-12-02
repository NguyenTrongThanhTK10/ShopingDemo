import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/utils/money_formatter.dart';
import '../../catalog/domain/product.dart';
import '../../catalog/presentation/product_detail_screen.dart';
import '../../catalog/presentation/providers/catalog_providers.dart';
import '../../catalog/presentation/widgets/product_image.dart';
import '../domain/demo_live_session.dart';
import 'demo_live_room_screen.dart';
import 'widgets/live_scene.dart';

class LiveVideoScreen extends ConsumerWidget {
  const LiveVideoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final products = ref.watch(productsProvider);
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Live & Video',
            style: text.bodyLarge?.copyWith(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -.45,
            ),
          ),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Live'),
              Tab(text: 'Video'),
            ],
          ),
        ),
        body: products.when(
          data: (items) => TabBarView(
            children: [
              _MediaPage(products: items, type: _MediaType.live),
              _MediaPage(products: items, type: _MediaType.video),
            ],
          ),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => Center(
            child: FilledButton.tonalIcon(
              onPressed: () => ref.invalidate(productsProvider),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tải lại sản phẩm'),
            ),
          ),
        ),
      ),
    );
  }
}

enum _MediaType { live, video }

class _MediaPage extends StatelessWidget {
  const _MediaPage({required this.products, required this.type});

  final List<Product> products;
  final _MediaType type;

  void _openProduct(BuildContext context, Product product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(productId: product.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (type == _MediaType.live) return _LiveFeed(products: products);
    final picks = products.take(6).toList();
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppBreakpoints.formMaxWidth,
        ),
        child: ListView(
          key: const ValueKey('video-feed'),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            const _MediaNotice(isLive: false),
            if (picks.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                'Sản phẩm nổi bật',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) => GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: picks.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: constraints.maxWidth >= 600 ? 3 : 2,
                    mainAxisExtent: 244,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemBuilder: (context, index) {
                    final product = picks[index];
                    return _VideoProductTile(
                      product: product,
                      onTap: () => _openProduct(context, product),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LiveFeed extends StatelessWidget {
  const _LiveFeed({required this.products});

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    final catalog = {for (final product in products) product.id: product};
    final rooms = [
      for (final session in demoLiveSessions)
        if (session.productIds.any(catalog.containsKey))
          (
            session: session,
            products: [for (final id in session.productIds) ?catalog[id]],
          ),
    ];

    Widget roomCard(int index, {bool featured = false}) {
      final room = rooms[index];
      return _LiveSessionCard(
        session: room.session,
        cover: room.products.first,
        productCount: room.products.length,
        featured: featured,
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DemoLiveRoomScreen(
              session: room.session,
              products: room.products,
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppBreakpoints.formMaxWidth,
        ),
        child: ListView(
          key: const ValueKey('live-feed'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Text(
              'Phiên live mẫu',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            if (rooms.isEmpty)
              const _MediaNotice(isLive: true)
            else ...[
              roomCard(0, featured: true),
              if (rooms.length > 1) ...[
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = constraints.maxWidth >= 270 ? 2 : 1;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 12) / columns;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (var index = 1; index < rooms.length; index++)
                          SizedBox(width: width, child: roomCard(index)),
                      ],
                    );
                  },
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _MediaNotice extends StatelessWidget {
  const _MediaNotice({required this.isLive});

  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      key: ValueKey(isLive ? 'live-empty-state' : 'video-empty-state'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            isLive ? Icons.live_tv_outlined : Icons.smart_display_outlined,
            size: 42,
            color: colors.primary,
          ),
          const SizedBox(height: 10),
          Text(
            isLive ? 'Chưa có phiên live' : 'Chưa có video mới',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 5),
          Text(
            isLive
                ? 'Các phiên mẫu sẽ xuất hiện khi tải được sản phẩm của shop.'
                : 'Video giới thiệu sản phẩm sẽ xuất hiện tại đây.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _LiveSessionCard extends StatelessWidget {
  const _LiveSessionCard({
    required this.session,
    required this.cover,
    required this.productCount,
    required this.featured,
    required this.onTap,
  });

  final DemoLiveSession session;
  final Product cover;
  final int productCount;
  final bool featured;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final textGrowth = (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(
      0.0,
      20.0,
    );
    return Material(
      color: const Color(0xFF2B2227),
      borderRadius: BorderRadius.circular(
        featured ? AppRadius.xl : AppRadius.lg,
      ),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: (featured ? 230 : 213) + textGrowth * 3,
        child: Stack(
          fit: StackFit.expand,
          children: [
            LiveHostImage(
              session: session,
              product: cover,
              alignment: featured
                  ? const Alignment(0, -.48)
                  : Alignment.topCenter,
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black26,
                    Colors.transparent,
                    Color(0xF4171419),
                  ],
                  stops: [0, .25, 1],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(featured ? 14 : 9),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DemoLiveBadge(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              session.shopName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelMedium?.copyWith(
                                color: Colors.white70,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              session.title,
                              maxLines: featured ? 2 : 3,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  (featured ? text.titleLarge : text.titleSmall)
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                            ),
                            if (featured) ...[
                              const SizedBox(height: 5),
                              Text(
                                '$productCount sản phẩm · Vào phòng',
                                style: text.labelMedium?.copyWith(
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (featured) ...[
                        const SizedBox(width: 8),
                        const CircleAvatar(
                          radius: 21,
                          backgroundColor: Color(0xEFFFFFFF),
                          foregroundColor: Color(0xFF492528),
                          child: Icon(Icons.play_arrow_rounded, size: 26),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: ValueKey('demo-live-${session.id}'),
                onTap: onTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoProductTile extends StatelessWidget {
  const _VideoProductTile({required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: ProductImage(product: product)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    formatVnd(product.price),
                    style: Theme.of(context).textTheme.labelLarge
                        ?.copyWith(color: colors.primary),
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
