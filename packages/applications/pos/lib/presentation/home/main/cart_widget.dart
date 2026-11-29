// Flutter imports:
import 'package:design_system/theme/color.dart';
import 'package:flutter/material.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/radius.dart';

// Package imports:
import 'package:common/core/ext/number_ext.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/presentation/core/readable_tile.dart';

class CartItem extends StatelessWidget {
  final int index;
  final bool active;
  final bool haveOrder;
  final Function onTap;

  const CartItem({
    super.key,
    required this.index,
    required this.active,
    required this.haveOrder,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color =
        active ? AppColors.of(context).textPrimary : Colors.transparent;
    final background =
        active ? AppColors.of(context).sidebarSelected : Colors.transparent;
    return InkWell(
      onTap: () {
        onTap.call();
      },
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 60,
              color: background,
              child: Stack(
                children: [
                  Center(
                      child: Text(
                    index.toString(),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  )),
                  haveOrder
                      ? Positioned(
                          right: 10,
                          top: 10,
                          child: Container(
                            width: 10,
                            height: 10,
                            decoration: const BoxDecoration(
                              color: CustomColor.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                        )
                      : const SizedBox(),
                ],
              ),
            ),
          ),
          Container(height: 60, width: 3, color: color),
        ],
      ),
    );
  }
}

class CartOrderItem extends StatelessWidget {
  final String title;
  final int quantity;
  final double price;
  final String unit;
  final String priceDetail;
  final double discount;
  final bool allowOversell;
  final Function onRemove;
  final Function onAdd;
  final Function onEdit;
  final Function onEditPrice;
  final Function onToggleOversell;

  const CartOrderItem({
    super.key,
    required this.title,
    required this.quantity,
    required this.price,
    required this.unit,
    required this.discount,
    required this.priceDetail,
    required this.allowOversell,
    required this.onRemove,
    required this.onAdd,
    required this.onEdit,
    required this.onEditPrice,
    required this.onToggleOversell,
  });

  @override
  Widget build(BuildContext context) {
    getPriceDiscount() {
      if (discount > 0) {
        return SizedBox(
          width: 100,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '฿${formatDouble(price * quantity)}',
                style: TextStyle(
                  decoration: TextDecoration.lineThrough,
                  fontSize: 10,
                  color: AppColors.of(context).textSecondary,
                ),
              ),
              Text(
                '฿${formatDouble((price * quantity) - (discount * quantity))}',
                style: const TextStyle(
                  fontSize: 14,
                ),
              ),
            ],
          ),
        );
      }
      return SizedBox(
        width: 100,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '฿${formatDouble(price * quantity)}',
              style: const TextStyle(
                fontSize: 14,
              ),
            ),
            Text(
              priceDetail,
              style: TextStyle(
                color: AppColors.of(context).textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      );
    }

    // A tile's trailing slot is only so high: at a large text size the two
    // lines of the price shrink to it rather than overflow.
    Widget fittedPrice() => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerEnd,
          child: getPriceDiscount(),
        );
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < _wideMinWidth) {
        return _buildNarrow(context, fittedPrice());
      }
      return _buildWide(context, fittedPrice());
    });
  }

  /// A cart wide enough for the controls and the price beside the name.
  Widget _buildWide(BuildContext context, Widget price) {
    final tile = ReadableTile(
      label: _label(),
      onTap: () {
        onEditPrice.call();
      },
      dense: true,
      visualDensity: const VisualDensity(vertical: -3),
      title: Text(
        title,
        maxLines: 1,
        style: const TextStyle(
          fontSize: 16,
        ),
      ),
      subtitle: Text(
        unit,
        style: TextStyle(
          color: AppColors.of(context).textSecondary,
          fontSize: 14,
        ),
      ),
      trailing: SizedBox(
        width: _controlsWidth,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            ..._controls(context),
            const SizedBox(width: 4),
            // Read in the line's own node.
            ExcludeSemantics(child: price),
          ],
        ),
      ),
    );

    return tile;
  }

  /// The width of the quantity controls (with the labelled oversell pill)
  /// and the price, side by side.
  static const _controlsWidth = 360.0;

  /// The narrowest line that keeps the controls beside the name: the
  /// controls, the tile's 40 px of padding and 112 px for the name (512 px;
  /// every cart the app builds today, 309-400 px, is narrower).
  static const _wideMinWidth = _controlsWidth + 40 + 112;

  /// A narrow cart (a phone's, a tablet's or the desktop's panel): the
  /// name, unit and price on the first row, the quantity controls on a row
  /// of their own under them.
  Widget _buildNarrow(BuildContext context, Widget price) {
    return Column(
      children: [
        ReadableTile(
          label: _label(),
          onTap: () {
            onEditPrice.call();
          },
          dense: true,
          visualDensity: const VisualDensity(vertical: -3),
          title: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
            ),
          ),
          subtitle: Text(
            unit,
            style: TextStyle(
              color: AppColors.of(context).textSecondary,
              fontSize: 14,
            ),
          ),
          // Read in the line's own node.
          trailing: ExcludeSemantics(child: price),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: _controls(context),
          ),
        ),
      ],
    );
  }

  /// The line's oversell switch (a pill that says what it is), one less,
  /// its quantity and one more.
  List<Widget> _controls(BuildContext context) => [
        // The label gives way first, to an ellipsis, at a large text size.
        Flexible(
          child: SizedBox(
            height: 36,
            child: Tooltip(
              message: allowOversell
                  ? Languages.of(context).oversellAllowed(_line)
                  : Languages.of(context).allowOversell(_line),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () {
                  onToggleOversell.call();
                },
                child: Ink(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: ShapeDecoration(
                    color: allowOversell
                        ? CustomColor.warning.withValues(alpha: 0.1)
                        : AppColors.of(context).surfaceSunken,
                    shape: const StadiumBorder(),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        allowOversell
                            ? Icons.check_box
                            : Icons.check_box_outline_blank,
                        color: allowOversell
                            ? CustomColor.warning
                            : AppColors.of(context).textSecondary,
                        size: 18,
                      ),
                      const SizedBox(width: 4),
                      // The tooltip names the switch; this is its short face.
                      Flexible(
                        child: ExcludeSemantics(
                          child: Text(
                            Languages.of(context).oversellShort,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: allowOversell
                                  ? CustomColor.warning
                                  : AppColors.of(context).textSecondary,
                            ),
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
        const SizedBox(width: 4),
        SizedBox(
          width: 36,
          height: 36,
          child: _named(
            Languages.of(context).oneLess(_line),
            InkResponse(
              onTap: () {
                onRemove.call();
              },
              child: Ink(
                // Neutral, as one more is: red read as delete.
                decoration: ShapeDecoration(
                  color: AppColors.of(context).surfaceSunken,
                  shape: const CircleBorder(),
                ),
                child: Icon(
                  Icons.remove,
                  color: AppColors.of(context).textPrimary,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.tag),
            onTap: () {
              onEdit.call();
            },
            // An outlined chip: it reads as something to tap and edit.
            child: Container(
              width: 50,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.of(context).border),
                borderRadius: BorderRadius.circular(AppRadius.tag),
              ),
              child: Text(
                '${quantity}x',
                // Starts with the visible "2x", then says what the button
                // does, to which line.
                semanticsLabel:
                    '${quantity}x ${Languages.of(context).changeQuantity(_line)}',
                textAlign: TextAlign.center,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: 36,
          height: 36,
          child: _named(
            Languages.of(context).oneMore(_line),
            InkResponse(
              onTap: () {
                onAdd.call();
              },
              child: Ink(
                decoration: ShapeDecoration(
                  color: AppColors.of(context).surfaceSunken,
                  shape: const CircleBorder(),
                ),
                child: Icon(
                  Icons.add,
                  color: AppColors.of(context).textPrimary,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
      ];

  /// Which line a button acts on: the cart has a line per product and unit.
  String get _line => '$title $unit';

  /// What the line reads: quantity, product, unit and amount to pay, then
  /// the full amount when discounted, or else the price's kind.
  String _label() {
    final full = '฿${formatDouble(price * quantity)}';
    if (discount <= 0) return '${quantity}x $title $unit $full $priceDetail';
    final paid = '฿${formatDouble((price - discount) * quantity)}';
    return '${quantity}x $title $unit $paid ลดจาก $full';
  }

  /// A round icon button of the line, named for a screen reader.
  static Widget _named(String label, Widget button) =>
      Semantics(button: true, label: label, child: button);
}

/// Takes the chosen customer off the sale. Its tooltip names the customer: on
/// the web the tile's own title does not reach the semantics tree.
class CartCustomerRemoveButton extends StatelessWidget {
  final String customerName;
  final VoidCallback onPressed;

  const CartCustomerRemoveButton({
    super.key,
    required this.customerName,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: Languages.of(context).removeCustomer(customerName),
      splashRadius: 16,
      onPressed: onPressed,
      color: CustomColor.error,
      icon: const Icon(Icons.close, size: 24),
    );
  }
}

/// The sale's customer: none yet (tap to choose one), or the chosen one's
/// name and code with a button that takes them off the sale.
class CartCustomerTile extends StatelessWidget {
  final Customer? customer;
  final VoidCallback onChoose;
  final VoidCallback onRemove;

  const CartCustomerTile({
    super.key,
    required this.customer,
    required this.onChoose,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final chosen = customer;
    final title = chosen == null ? 'ข้อมูลลูกค้า' : chosen.name;
    final subtitle = chosen == null ? 'เลือกลูกค้า' : chosen.code;
    return ReadableTile(
      label: '$title\n$subtitle',
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: AppColors.of(context).surfaceSunken,
        foregroundColor: AppColors.of(context).textPrimary,
        child: const Icon(Icons.person, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontSize: 15)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 13)),
      trailing: chosen == null
          ? const Icon(Icons.arrow_forward_ios, size: 16)
          : CartCustomerRemoveButton(
              customerName: chosen.name,
              onPressed: onRemove,
            ),
      onTap: onChoose,
    );
  }
}
