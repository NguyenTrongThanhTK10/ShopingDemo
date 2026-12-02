import 'package:flutter/material.dart';

import '../../../catalog/domain/product.dart';
import '../../../catalog/presentation/widgets/product_image.dart';
import '../../domain/demo_live_session.dart';

class LiveHostImage extends StatelessWidget {
  const LiveHostImage({
    super.key,
    required this.session,
    required this.product,
    this.alignment = Alignment.topCenter,
  });

  final DemoLiveSession session;
  final Product product;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final asset = session.coverAsset;
    if (asset == null) return ProductImage(product: product);
    return Image.asset(
      asset,
      fit: BoxFit.cover,
      alignment: alignment,
      semanticLabel: 'Bối cảnh phiên mẫu của ${session.shopName}',
      errorBuilder: (_, _, _) => ProductImage(product: product),
    );
  }
}

class DemoLiveBadge extends StatelessWidget {
  const DemoLiveBadge({super.key});

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xFFB62E41),
      borderRadius: BorderRadius.circular(100),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.circle, color: Colors.white, size: 6),
          const SizedBox(width: 5),
          Text(
            'LIVE MẪU',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: .35,
            ),
          ),
        ],
      ),
    ),
  );
}
