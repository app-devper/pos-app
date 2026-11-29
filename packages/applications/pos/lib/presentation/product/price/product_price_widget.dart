// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/presentation/core/readable_option.dart';
import 'package:pos/presentation/product/core/catalogue_edit.dart';

const _priceMaxLength = 10;

class ProductPriceWidget extends StatefulWidget {
  final ProductUnit unit;
  final ProductPrice? price;
  final List<ProductPrice> prices;
  final Function(ProductPrice) onComplete;

  const ProductPriceWidget({
    super.key,
    required this.unit,
    required this.prices,
    required this.onComplete,
    this.price,
  });

  /// Opens the form as a dialog. A tap on the barrier does not close it: the
  /// text typed would be lost.
  static void show(
    BuildContext context, {
    required ProductUnit unit,
    required List<ProductPrice> prices,
    required Function(ProductPrice) onComplete,
    ProductPrice? price,
  }) {
    showCenterDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductPriceWidget(
        unit: unit,
        prices: prices,
        price: price,
        onComplete: onComplete,
      ),
    );
  }

  @override
  State<StatefulWidget> createState() => _ProductPriceWidgetState();
}

class _ProductPriceWidgetState extends State<ProductPriceWidget> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();

  /// The customer types this price may be bound to: its own when editing,
  /// the ones without a price yet when adding.
  late final List<ItemType> _customers;
  ItemType? _customerType;

  late CatalogueEdit<ProductPrice> _viewModel;

  final _productRepo = sl<ProductRepository>();
  late StreamSubscription<String> _errors;
  late StreamSubscription<ProductPrice> _completed;

  bool _loadingShown = false;

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onCompleted(ProductPrice data) {
    Navigator.of(context).pop();
    widget.onComplete(data);
  }

  void _onStateChanged() {
    final state = _viewModel.state.value;
    if (state.loading && !_loadingShown) {
      _loadingShown = true;
      showLoadingDialog(context);
    } else if (!state.loading && _loadingShown) {
      _loadingShown = false;
      hideLoadingDialog(context);
    }
  }

  @override
  void initState() {
    _viewModel = CatalogueEdit<ProductPrice>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _completed = _viewModel.completed.listen(_onCompleted);
    final price = widget.price;
    if (price != null) {
      _priceController.text = price.price.toString();
      _customers =
          customerTypes.where((c) => c.type == price.customerType).toList();
    } else {
      _customers = customerTypes
          .where((c) => !widget.prices.any((p) => p.customerType == c.type))
          .toList();
    }
    _customerType = _customers.firstOrNull;
    super.initState();
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _completed.cancel();
    _priceController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _save() {
    final unit = widget.unit;
    final param = ProductPriceParam(
      productId: unit.productId,
      unitId: unit.id,
      price: double.parse(_priceController.text.trim()),
      customerType: _customerType!.type,
    );
    final price = widget.price;
    if (price != null) {
      _viewModel
          .run(() => _productRepo.updateProductPriceById(price.id, param));
    } else {
      _viewModel.run(() => _productRepo.addProductPrice(param));
    }
  }

  @override
  Widget build(BuildContext context) {
    final price = widget.price;
    return AppFormDialogBody(
      title: price == null
          ? 'เพิ่มราคาขายใหม่'
          : 'แก้ไขราคาขาย ${price.getCustomerTypeDisplay()}',
      actionLabel: 'ยืนยัน',
      onAction: _save,
      onBack: () => Navigator.of(context).pop(),
      formKey: _formKey,
      danger: price != null && price.customerType != 'General'
          ? _buildDelete(price)
          : null,
      children: [
        Text(
          'โปรดระบุข้อมูลราคาขาย "${widget.unit.unit}"',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        DropdownButtonFormField<ItemType>(
          isExpanded: true,
          decoration: appFieldDecoration(
            context,
            label: 'ผูกกับประเภทลูกค้า',
            hint: 'เลือกประเภทลูกค้า',
          ),
          initialValue: _customerType,
          validator: (value) => value == null ? 'โปรดเลือกประเภทลูกค้า' : null,
          items: _customers
              .map<DropdownMenuItem<ItemType>>(
                  (value) => readableOption(value, value.name))
              .toList(),
          onChanged: (value) => setState(() => _customerType = value),
        ),
        TextFormField(
          autofocus: true,
          inputFormatters: [
            LengthLimitingTextInputFormatter(_priceMaxLength),
            ...moneyInputFormatters,
          ],
          controller: _priceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.done,
          decoration: appFieldDecoration(
            context,
            label: 'ราคาขายต่อหน่วย',
            hint: '0.00',
          ),
          validator: (value) =>
              FormValidators.money(value, label: 'ราคาขายต่อหน่วย'),
        ),
      ],
    );
  }

  Widget _buildDelete(ProductPrice price) {
    return TextButton(
      onPressed: () {
        showConfirmDialog(
          context,
          'ยืนยันการลบราคาขาย ${price.getCustomerTypeDisplay()}',
          () {
            _viewModel.run(() => _productRepo.removeProductPriceById(price.id));
          },
        );
      },
      style: TextButton.styleFrom(
        foregroundColor: CustomColor.error,
        minimumSize: const Size.fromHeight(48),
      ),
      child: const Text(
        'ลบราคาขาย',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
