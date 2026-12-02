import 'package:flutter/material.dart';

import '../../../../app/theme/design_tokens.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../checkout/domain/checkout_quote.dart';

class HomeOfferBanner extends StatelessWidget {
  const HomeOfferBanner({
    required this.subtotal,
    required this.appliedVoucher,
    required this.onOpen,
    super.key,
  });

  final int subtotal;
  final DemoVoucher? appliedVoucher;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final applied = (appliedVoucher?.discountFor(subtotal) ?? 0) > 0
        ? appliedVoucher
        : null;
    final best = applied ?? DemoVoucher.bestFor(subtotal);
    final next = DemoVoucher.nextToUnlock(subtotal);
    final saving = best?.discountFor(subtotal) ?? 0;
    final detail = switch ((applied, best, next)) {
      (final voucher?, _, _) => 'Mã ${voucher.code} trong giỏ',
      (_, final voucher?, _) => 'Dùng mã ${voucher.code} cho giỏ hiện tại',
      (_, _, final voucher?) when subtotal > 0 =>
        'Thêm ${_amount(voucher.spendNeeded(subtotal))} để mở mã ${voucher.code}',
      (_, _, final voucher?) => 'Cho đơn từ ${_amount(voucher.minimumSpend)}',
      _ => null,
    };

    const foreground = Color(0xFFFFF7EE);
    const background = Color(0xFF793024);
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF662820), Color(0xFFB44430)],
          ),
        ),
        child: InkWell(
          onTap: onOpen,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= 620;
              final showPhoto =
                  constraints.maxWidth >= 278 &&
                  MediaQuery.textScalerOf(context).scale(14) <= 19;
              final photoWidth = (constraints.maxWidth * .43).clamp(0.0, 390.0);
              final separator = showPhoto && !wide ? '\n' : ' ';
              final headline = saving == 0
                  ? 'Ưu đãi${separator}mua sắm'
                  : '${applied == null ? 'Có thể giảm' : 'Đã giảm'}$separator${_amount(saving)}';

              return Stack(
                children: [
                  if (showPhoto)
                    Positioned(
                      top: 8,
                      bottom: 8,
                      right: 8,
                      width: photoWidth,
                      child: ClipRRect(
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(68),
                          topRight: Radius.circular(17),
                          bottomLeft: Radius.circular(17),
                          bottomRight: Radius.circular(17),
                        ),
                        child: Image.asset(
                          'assets/products/earbuds.jpg',
                          fit: BoxFit.cover,
                          excludeFromSemantics: true,
                        ),
                      ),
                    ),
                  ConstrainedBox(
                    constraints: BoxConstraints(minHeight: wide ? 230 : 182),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        wide ? 32 : 18,
                        18,
                        showPhoto ? photoWidth + 18 : 18,
                        18,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            headline,
                            style:
                                (wide
                                        ? theme.textTheme.headlineLarge
                                        : theme.textTheme.headlineMedium)
                                    ?.copyWith(
                                      color: foreground,
                                      fontWeight: FontWeight.w800,
                                      height: 1.13,
                                    ),
                          ),
                          if (detail != null) ...[
                            const SizedBox(height: 7),
                            Text(
                              detail,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: foreground,
                              ),
                            ),
                          ],
                          const SizedBox(height: 13),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: foreground,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Xem voucher',
                                      style: theme.textTheme.labelMedium
                                          ?.copyWith(
                                            color: background,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 15,
                                    color: background,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  String _amount(int value) => formatVnd(value).replaceAll(' ₫', '\u00a0₫');
}
