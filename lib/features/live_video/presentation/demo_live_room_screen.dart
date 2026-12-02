import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/design_tokens.dart';
import '../../../core/utils/money_formatter.dart';
import '../../cart/presentation/cart_screen.dart';
import '../../cart/presentation/providers/cart_provider.dart';
import '../../catalog/domain/product.dart';
import '../../catalog/presentation/product_detail_screen.dart';
import '../../catalog/presentation/widgets/product_image.dart';
import '../../catalog/presentation/widgets/product_selection_sheet.dart';
import '../domain/demo_live_session.dart';
import 'widgets/live_scene.dart';

/// A local shopping room with an illustrated broadcast and session controls.
class DemoLiveRoomScreen extends ConsumerStatefulWidget {
  const DemoLiveRoomScreen({
    required this.session,
    required this.products,
    super.key,
  }) : assert(products.length > 0);

  final DemoLiveSession session;
  final List<Product> products;

  @override
  ConsumerState<DemoLiveRoomScreen> createState() => _DemoLiveRoomScreenState();
}

class _DemoLiveRoomScreenState extends ConsumerState<DemoLiveRoomScreen> {
  final _commentController = TextEditingController();
  final _commentFocus = FocusNode();
  final _chatScroll = ScrollController();
  final _comments = <String>[];
  Timer? _rotationTimer;
  int _productIndex = 0;
  bool _paused = false;
  bool _closeUp = false;
  bool _liked = false;

  Product get _product => widget.products[_productIndex];

  @override
  void initState() {
    super.initState();
    _scheduleRotation();
  }

  void _scheduleRotation() {
    _rotationTimer?.cancel();
    if (_paused || widget.products.length < 2) return;
    _rotationTimer = Timer.periodic(const Duration(seconds: 12), (_) {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (mounted &&
          !_commentFocus.hasFocus &&
          (lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
          (ModalRoute.of(context)?.isCurrent ?? false)) {
        _selectProduct(
          (_productIndex + 1) % widget.products.length,
          manual: false,
        );
      }
    });
  }

  @override
  void dispose() {
    _rotationTimer?.cancel();
    _chatScroll.dispose();
    _commentFocus.dispose();
    _commentController.dispose();
    super.dispose();
  }

  void _selectProduct(int index, {bool manual = true}) {
    setState(() => _productIndex = index);
    if (manual) _scheduleRotation();
  }

  void _toggleRotation() {
    setState(() => _paused = !_paused);
    _scheduleRotation();
  }

  void _sendComment() {
    final message = _commentController.text.trim();
    if (message.isEmpty) return;
    setState(() => _comments.add('Bạn: $message'));
    _commentController.clear();
    _commentFocus.unfocus();
    if (_chatScroll.hasClients) _chatScroll.jumpTo(0);
  }

  void _openProduct(Product product) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(productId: product.id),
      ),
    );
  }

  Future<void> _addToCart(Product product) async {
    ProductVariant? availableVariant;
    for (final variant in product.variants) {
      if (variant.stock > 0) {
        availableVariant = variant;
        break;
      }
    }
    if (availableVariant == null) return;
    final selection = await showProductSelectionSheet(
      context,
      product: product,
      initialVariant: availableVariant,
      initialQuantity: 1,
      action: ProductPurchaseAction.addToCart,
    );
    if (!mounted || selection == null) return;
    ref
        .read(cartProvider.notifier)
        .add(product, selection.variant, quantity: selection.quantity);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Đã thêm ${selection.quantity} sản phẩm vào giỏ'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _showProducts() async {
    _commentFocus.unfocus();
    final index = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => _LiveProductSheet(
        products: widget.products,
        pinnedIndex: _productIndex,
        onOpenProduct: (product) {
          Navigator.of(sheetContext).pop();
          _openProduct(product);
        },
      ),
    );
    if (mounted && index != null) _selectProduct(index);
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final comments = [...widget.session.talkingPoints, ..._comments];
    final cartCount = ref.watch(cartProvider).totalQuantity;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final textTheme = Theme.of(context).textTheme;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        key: const ValueKey('demo-live-room'),
        backgroundColor: const Color(0xFF161419),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 510),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: reduceMotion ? Duration.zero : AppMotion.transition,
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, ?current],
                  ),
                  child: _closeUp
                      ? ColoredBox(
                          key: ValueKey(product.id),
                          color: const Color(0xFF252128),
                          child: ProductImage(
                            product: product,
                            fit: BoxFit.contain,
                          ),
                        )
                      : LiveHostImage(
                          key: const ValueKey('live-host-scene'),
                          session: widget.session,
                          product: product,
                        ),
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0xE0161318),
                        Colors.transparent,
                        Color(0x51161318),
                        Color(0xF2161318),
                      ],
                      stops: [0, .23, .54, .95],
                    ),
                  ),
                ),
                SafeArea(
                  minimum: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxHeight < 420;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _LiveRoomHeader(
                            session: widget.session,
                            compact: compact,
                          ),
                          Expanded(
                            child: Align(
                              alignment: Alignment.bottomCenter,
                              child: SizedBox(
                                height: compact ? 88 : 126,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: ListView.builder(
                                        key: const ValueKey('live-comments'),
                                        controller: _chatScroll,
                                        reverse: true,
                                        padding: EdgeInsets.zero,
                                        itemCount: comments.length,
                                        itemBuilder: (context, index) =>
                                            _LiveMessage(
                                              message:
                                                  comments[comments.length -
                                                      index -
                                                      1],
                                            ),
                                      ),
                                    ),
                                    if (!compact) ...[
                                      const SizedBox(width: 8),
                                      Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          _OverlayButton(
                                            tooltip: _closeUp
                                                ? 'Về góc người bán'
                                                : 'Xem cận cảnh sản phẩm',
                                            onPressed: () => setState(
                                              () => _closeUp = !_closeUp,
                                            ),
                                            icon: _closeUp
                                                ? Icons.person_outline_rounded
                                                : Icons
                                                      .center_focus_strong_rounded,
                                          ),
                                          const SizedBox(height: 6),
                                          _OverlayButton(
                                            tooltip: _liked
                                                ? 'Bỏ thích phiên live'
                                                : 'Thích phiên live',
                                            onPressed: () => setState(
                                              () => _liked = !_liked,
                                            ),
                                            icon: _liked
                                                ? Icons.favorite_rounded
                                                : Icons.favorite_border_rounded,
                                            color: _liked
                                                ? const Color(0xFFFF7892)
                                                : Colors.white,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (!compact) ...[
                            const SizedBox(height: 8),
                            _PinnedProduct(
                              product: product,
                              position: _productIndex + 1,
                              productCount: widget.products.length,
                              paused: _paused,
                              onPause: _toggleRotation,
                              onNext: () => _selectProduct(
                                (_productIndex + 1) % widget.products.length,
                              ),
                              onOpen: () => _openProduct(product),
                              onAdd:
                                  product.variants.any(
                                    (variant) => variant.stock > 0,
                                  )
                                  ? () => _addToCart(product)
                                  : null,
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  key: const ValueKey('live-comment-field'),
                                  controller: _commentController,
                                  focusNode: _commentFocus,
                                  keyboardAppearance: Brightness.dark,
                                  cursorColor: Colors.white,
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: Colors.white,
                                  ),
                                  textInputAction: TextInputAction.send,
                                  onSubmitted: (_) => _sendComment(),
                                  decoration: InputDecoration(
                                    hintText: 'Bình luận…',
                                    hintStyle: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                    contentPadding: const EdgeInsets.only(
                                      left: 13,
                                      top: 9,
                                      bottom: 9,
                                    ),
                                    filled: true,
                                    fillColor: const Color(0xE4242127),
                                    border: _composerBorder(Colors.white24),
                                    enabledBorder: _composerBorder(
                                      Colors.white24,
                                    ),
                                    focusedBorder: _composerBorder(
                                      Colors.white70,
                                    ),
                                    suffixIcon: IconButton(
                                      key: const ValueKey('live-comment-send'),
                                      tooltip: 'Gửi bình luận mẫu',
                                      onPressed: _sendComment,
                                      color: Colors.white,
                                      icon: const Icon(
                                        Icons.send_rounded,
                                        size: 19,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              _OverlayButton(
                                key: const ValueKey('live-products-button'),
                                tooltip: 'Sản phẩm trong live',
                                onPressed: _showProducts,
                                icon: Icons.storefront_outlined,
                                badge: widget.products.length,
                              ),
                              const SizedBox(width: 4),
                              _OverlayButton(
                                key: const ValueKey('live-cart-button'),
                                tooltip: 'Mở giỏ hàng',
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const CartScreen(),
                                  ),
                                ),
                                icon: Icons.shopping_bag_outlined,
                                badge: cartCount,
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  OutlineInputBorder _composerBorder(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.pill),
    borderSide: BorderSide(color: color),
  );
}

class _LiveRoomHeader extends StatelessWidget {
  const _LiveRoomHeader({required this.session, required this.compact});

  final DemoLiveSession session;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _OverlayButton(
              tooltip: 'Rời phòng live',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: Icons.close_rounded,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    session.shopName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Phiên quảng bá sản phẩm mô phỏng',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelSmall?.copyWith(
                      color: Colors.white70,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const DemoLiveBadge(),
          ],
        ),
        if (!compact) ...[
          const SizedBox(height: 7),
          Text(
            session.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: .94),
            ),
          ),
        ],
      ],
    );
  }
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.color = Colors.white,
    this.badge = 0,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final IconData icon;
  final Color color;
  final int badge;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: const Color(0xCF211C23),
      foregroundColor: color,
    ),
    icon: Badge.count(
      count: badge,
      isLabelVisible: badge > 0,
      child: Icon(icon, size: 21),
    ),
  );
}

class _LiveMessage extends StatelessWidget {
  const _LiveMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xB5221F25),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        message,
        style: Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: Colors.white),
      ),
    ),
  );
}

class _PinnedProduct extends StatelessWidget {
  const _PinnedProduct({
    required this.product,
    required this.position,
    required this.productCount,
    required this.paused,
    required this.onPause,
    required this.onNext,
    required this.onOpen,
    required this.onAdd,
  });

  final Product product;
  final int position;
  final int productCount;
  final bool paused;
  final VoidCallback onPause;
  final VoidCallback onNext;
  final VoidCallback onOpen;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const accent = Color(0xFFFFAA90);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.quick;
    return Material(
      color: const Color(0xF4252128),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: Colors.white24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 0, 8, 8),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.push_pin_outlined, color: accent, size: 15),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Sản phẩm ghim · $position/$productCount',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ),
                if (productCount > 1) ...[
                  IconButton(
                    tooltip: paused
                        ? 'Tự chuyển sản phẩm'
                        : 'Tạm dừng tự chuyển',
                    onPressed: onPause,
                    icon: Icon(
                      paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                    ),
                    iconSize: 19,
                    color: Colors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                  IconButton(
                    key: const ValueKey('live-next-product'),
                    tooltip: 'Sản phẩm tiếp theo',
                    onPressed: onNext,
                    icon: const Icon(Icons.skip_next_rounded),
                    iconSize: 21,
                    color: Colors.white,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ],
            ),
            if (productCount == 1) const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: const ValueKey('live-featured-product'),
                    onTap: onOpen,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    child: AnimatedSwitcher(
                      duration: duration,
                      child: Row(
                        key: ValueKey(product.id),
                        children: [
                          _LiveProductPhoto(product: product),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  product.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  formatVnd(product.price),
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Tooltip(
                  message: onAdd == null
                      ? 'Hết hàng'
                      : 'Thêm sản phẩm live vào giỏ',
                  child: FilledButton(
                    key: const ValueKey('live-add-to-cart'),
                    onPressed: onAdd,
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: const Color(0xFF38190E),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      disabledBackgroundColor: Colors.white12,
                      disabledForegroundColor: Colors.white60,
                    ),
                    child: Text(onAdd == null ? 'Hết hàng' : 'Thêm'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveProductSheet extends StatelessWidget {
  const _LiveProductSheet({
    required this.products,
    required this.pinnedIndex,
    required this.onOpenProduct,
  });

  final List<Product> products;
  final int pinnedIndex;
  final ValueChanged<Product> onOpenProduct;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: FractionallySizedBox(
        heightFactor: .58,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Sản phẩm trong live mẫu',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng danh sách',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                itemCount: products.length,
                separatorBuilder: (_, _) => const Divider(height: 16),
                itemBuilder: (context, index) {
                  final product = products[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.only(left: 4, right: 0),
                    leading: _LiveProductPhoto(product: product),
                    title: Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(formatVnd(product.price)),
                    trailing: IconButton.filledTonal(
                      tooltip: index == pinnedIndex
                          ? 'Đang ghim'
                          : 'Ghim ${product.name}',
                      onPressed: index == pinnedIndex
                          ? null
                          : () => Navigator.of(context).pop(index),
                      icon: Icon(
                        index == pinnedIndex
                            ? Icons.push_pin_rounded
                            : Icons.push_pin_outlined,
                        size: 19,
                      ),
                    ),
                    onTap: () => onOpenProduct(product),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveProductPhoto extends StatelessWidget {
  const _LiveProductPhoto({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(AppRadius.md),
    child: SizedBox(
      width: 50,
      height: 50,
      child: ProductImage(product: product, compact: true),
    ),
  );
}
