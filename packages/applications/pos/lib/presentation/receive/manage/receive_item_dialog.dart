import 'package:flutter/material.dart';
import 'package:common/core/ext/date_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/widgets/dialogs.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/receive/receive_item.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/core/date_form_field.dart';
import 'package:pos/presentation/stock_count/manage/stock_count_item_picker_widget.dart';

class ReceiveItemDialog extends StatefulWidget {
  final String receiveId;
  final List<Product> products;
  const ReceiveItemDialog(
      {super.key, required this.receiveId, required this.products});

  /// Opens the dialog and returns the line it was given, or null. A tap on
  /// the barrier does not close it: what was typed would be lost.
  static Future<ReceiveItem?> show(
    BuildContext context, {
    required String receiveId,
    required List<Product> products,
  }) =>
      showDialog<ReceiveItem>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            ReceiveItemDialog(receiveId: receiveId, products: products),
      );

  @override
  State<ReceiveItemDialog> createState() => _ReceiveItemDialogState();
}

class _ReceiveItemDialogState extends State<ReceiveItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantity = TextEditingController();
  final _cost = TextEditingController();
  final _lot = TextEditingController();
  final _expiry = TextEditingController();
  final _productName = TextEditingController();
  Product? _product;

  @override
  void dispose() {
    for (final controller in [_quantity, _cost, _lot, _expiry, _productName]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Opens the app's product picker with its search (the one a stock count
  /// uses); the chosen product names the field and sets the cost.
  void _pickProduct() {
    showCenterDialog(
      context: context,
      builder: (_) => StockCountItemPickerWidget.product(
        onProductSelected: _choose,
      ),
    );
  }

  /// The page's own record of the picked product when it has one, else the
  /// one the picker loaded: the picker's list may be newer than the page's.
  void _choose(ProductUnitItem item) {
    final product = widget.products.where((p) => p.id == item.id).firstOrNull ??
        _fromPicked(item);
    setState(() {
      _product = product;
      _productName.text = product.name;
      _cost.text = '${product.costPrice}';
    });
  }

  static Product _fromPicked(ProductUnitItem item) => Product(
        id: item.id,
        name: item.name,
        nameEn: item.nameEn,
        description: item.description,
        costPrice: item.unit.costPrice,
        unit: item.unit.unit,
        status: item.status,
        category: item.category,
        createdDate: item.createdDate,
        units: [item.unit],
        prices: item.prices,
        stocks: item.stocks,
      );

  void _add() {
    Navigator.pop(
        context,
        ReceiveItem(
          receiveId: widget.receiveId,
          productId: _product!.id,
          product: _product,
          quantity: int.parse(_quantity.text.trim()),
          costPrice: double.parse(_cost.text.trim()),
          lotNumber: _lot.text.trim(),
          expireDate: _expiry.text.trim().toServerDate(),
        ));
  }

  @override
  Widget build(BuildContext context) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: appFormMaxWidth),
          child: AppFormDialogBody(
            title: 'เพิ่มรายการรับสินค้า',
            actionLabel: 'ยืนยัน',
            onAction: _add,
            onBack: () => Navigator.pop(context),
            formKey: _formKey,
            children: _fields(),
          ),
        ),
      );

  List<Widget> _fields() => [
        TextFormField(
          controller: _productName,
          readOnly: true,
          decoration: appFieldDecoration(context,
              label: 'สินค้า', suffix: const Icon(Icons.search)),
          onTap: _pickProduct,
          validator: (_) => _product == null ? 'กรุณาเลือกสินค้า' : null,
        ),
        TextFormField(
          controller: _quantity,
          inputFormatters: wholeNumberFormatters,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          decoration: appFieldDecoration(context,
              label: 'จำนวน (${_product?.unit ?? "หน่วยหลัก"})'),
          validator: (v) =>
              FormValidators.wholeNumber(v, label: 'จำนวน', min: 1),
        ),
        TextFormField(
          controller: _cost,
          inputFormatters: moneyInputFormatters,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          decoration: appFieldDecoration(context, label: 'ต้นทุนต่อหน่วย'),
          validator: (v) => FormValidators.money(v, label: 'ต้นทุนต่อหน่วย'),
        ),
        TextFormField(
          controller: _lot,
          textInputAction: TextInputAction.next,
          decoration: appFieldDecoration(context, label: 'เลขล็อต'),
          validator: (v) => FormValidators.required(v, 'เลขล็อต'),
        ),
        DateFormField(
          controller: _expiry,
          label: 'วันหมดอายุ',
          pickerTooltip: Languages.of(context).pickExpiryDate,
          textInputAction: TextInputAction.done,
        ),
      ];
}
