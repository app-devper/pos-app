// Flutter imports:
import 'package:design_system/theme/color.dart';
import 'package:flutter/material.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/ext/date_ext.dart';
import 'package:common/core/ext/number_ext.dart';

// Project imports:
import 'package:pos/domain/model/order/order_item.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/presentation/core/readable_option.dart';
import 'package:design_system/widgets/dialogs.dart';
import 'package:design_system/widgets/title_bar.dart';

// Trailing controls of the line dialog's list tiles.
const double _choiceWidth = 200;
const double _numberFieldWidth = 140;
const double _removeButtonWidth = 180;
const double _removeButtonHeight = 40;

class OrderItemWidget extends StatefulWidget {
  final OrderItem orderItem;
  final Function onRemove;

  const OrderItemWidget({
    super.key,
    required this.orderItem,
    required this.onRemove,
  });

  @override
  State createState() => _OrderItemWidgetState();
}

class _OrderItemWidgetState extends State<OrderItemWidget> {
  late OrderItem _orderItem;
  late TextEditingController _quantityController;
  late TextEditingController _discountPercentController;
  late TextEditingController _discountAmountController;

  double getValue(String value) {
    if (value.isEmpty || value == "." || value == "0") {
      return 0;
    } else {
      return double.parse(value);
    }
  }

  /// The discount as a percentage of the price. A line with no price has no
  /// percentage to show — dividing by it gave Infinity or NaN.
  String _percentText() {
    final price = _orderItem.priceType.price;
    if (_orderItem.discount <= 0 || price <= 0) return "";
    return formatPrice(_orderItem.discount * 100 / price);
  }

  /// The discount per unit, without thousands separators: the field takes
  /// digits and a point only, and would cut "1,250.00" at its comma.
  String _amountText() =>
      _orderItem.discount > 0 ? formatPrice(_orderItem.discount) : "";

  @override
  void initState() {
    _orderItem = widget.orderItem;
    _quantityController =
        TextEditingController(text: _orderItem.quantity.toString());
    _discountPercentController = TextEditingController(text: _percentText());
    _discountAmountController = TextEditingController(
      text: _amountText(),
    );
    super.initState();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _discountPercentController.dispose();
    _discountAmountController.dispose();
    super.dispose();
  }

  /// A price as its dropdown names it: the amount, then whom it is for.
  static String _priceLabel(ProductPrice price) =>
      "฿${formatDouble(price.price)} ${price.getCustomerTypePrice()}";

  @override
  Widget build(BuildContext context) {
    getTextDisplay(String value) {
      return SizedBox(
        width: _choiceWidth,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(value),
            Icon(Icons.arrow_drop_down,
                color: AppColors.of(context).textSecondary),
          ],
        ),
      );
    }

    Widget buildInlineNumberField({
      required TextEditingController controller,
      required void Function(String) onChanged,
      String? prefixText,
      String? suffixText,
    }) {
      return SizedBox(
        width: _numberFieldWidth,
        child: TextField(
          controller: controller,
          textAlign: TextAlign.end,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))
          ],
          decoration: appFieldDecoration(context, dense: true).copyWith(
            prefixText: prefixText,
            suffixText: suffixText,
          ),
          onChanged: onChanged,
        ),
      );
    }

    getStockPriceType() {
      final stock = _orderItem.priceType.stock;

      getSubtitle(ProductStock stock, ProductUnit unit) {
        if (stock.costPrice > 0 && stock.price > 0) {
          return Text(
              'C: ฿${formatDouble(stock.costPrice)}, P: ฿${formatDouble(stock.price)}');
        } else if (stock.costPrice > 0) {
          return Text('C: ฿${formatDouble(stock.costPrice)}');
        } else if (stock.price > 0) {
          return Text('P: ฿${formatDouble(stock.price)}');
        } else {
          return Text('C: ฿${formatDouble(unit.costPrice)}');
        }
      }

      if (stock != null) {
        return ListTile(
          visualDensity: const VisualDensity(vertical: -4),
          title: const Text("สต็อก"),
          subtitle: getSubtitle(stock, _orderItem.product.unit),
          trailing: getTextDisplay(stock.importDate.formatDate()),
          onTap: () {
            _showStockPicker(context);
          },
        );
      } else {
        return const ListTile(
          visualDensity: VisualDensity(vertical: -4),
          title: Text("สต็อก"),
          subtitle: Text('ไม่มีข้อมูลสต็อก'),
        );
      }
    }

    return Column(
      children: [
        ListTile(
          title: const Text('จำนวนสินค้า'),
          trailing: buildInlineNumberField(
            controller: _quantityController,
            suffixText: _orderItem.unit,
            onChanged: (value) {
              setState(() {
                _orderItem.updateQuantity(getValue(value));
              });
            },
          ),
        ),
        const Divider(height: 1),
        getStockPriceType(),
        const Divider(height: 1),
        ListTile(
          title: const Text('ราคาสินค้า'),
          trailing: SizedBox(
            width: _choiceWidth,
            child: DropdownButtonFormField<ProductPrice>(
              isDense: true,
              isExpanded: true,
              initialValue: _orderItem.product.prices
                  .where((price) =>
                      price.customerType == _orderItem.priceType.type)
                  .firstOrNull,
              decoration: appFieldDecoration(context, dense: true),
              selectedItemBuilder: (_) => chosenLabels(
                  _orderItem.product.prices.map(_priceLabel),
                  overflow: TextOverflow.ellipsis),
              items: [
                for (final price in _orderItem.product.prices)
                  readableOption(price, _priceLabel(price),
                      overflow: TextOverflow.ellipsis),
              ],
              onChanged: (price) {
                if (price == null) {
                  return;
                }
                setState(() {
                  _orderItem.overridePriceType(price.customerType);
                  _discountPercentController.text = _percentText();
                });
              },
            ),
          ),
        ),
        const Divider(height: 1),
        ListTile(
          title: const Text('ส่วนลดสินค้า (%)'),
          trailing: buildInlineNumberField(
            controller: _discountPercentController,
            suffixText: '%',
            onChanged: (value) {
              setState(() {
                _orderItem.updateDiscountByPercent(getValue(value));
                _discountAmountController.text = _amountText();
              });
            },
          ),
        ),
        const Divider(height: 1),
        ListTile(
          title: const Text('ส่วนลดสินค้า (฿)'),
          trailing: buildInlineNumberField(
            controller: _discountAmountController,
            prefixText: '฿',
            onChanged: (value) {
              setState(() {
                _orderItem.updateDiscount(getValue(value));
                _discountPercentController.text = _percentText();
              });
            },
          ),
        ),
        const Divider(height: 1),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: SizedBox(
            width: _removeButtonWidth,
            height: _removeButtonHeight,
            child: TextButton(
              onPressed: () {
                widget.onRemove();
              },
              child: const Text(
                'ยกเลิกสินค้า',
                style: TextStyle(
                    color: CustomColor.error,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Rings this line up against a batch the cashier picks.
  ///
  /// This used to open the Product's reorder screen, which saved a new
  /// sell-first order to the server for every till the moment it was
  /// confirmed — a catalogue change made from inside a line edit. Picking a
  /// batch now changes this line of this sale and nothing else.
  void _showStockPicker(BuildContext context) {
    final stocks = [..._orderItem.product.stocks]
      ..sort((a, b) => a.sequence.compareTo(b.sequence));
    final current = _orderItem.priceType.stock?.id;
    showCenterDialog(
      context: context,
      builder: (dialogContext) => Column(
        children: [
          TitleBar(
            title: "เลือกล็อต ${_orderItem.product.unit.unit}",
            onBack: () => Navigator.pop(dialogContext),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: stocks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, index) {
                final stock = stocks[index];
                return ListTile(
                  key: Key('stock-${stock.id}'),
                  selected: stock.id == current,
                  title: Text(stock.importDate.formatDate()),
                  subtitle: Text(
                      'ล็อต ${stock.lotNumber} · คงเหลือ ${stock.quantity}'),
                  trailing:
                      stock.id == current ? const Icon(Icons.check) : null,
                  onTap: () {
                    Navigator.pop(dialogContext);
                    setState(() {
                      _orderItem.chooseStock(stock);
                      _discountPercentController.text = _percentText();
                    });
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
