// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/ext/date_ext.dart';
import 'package:common/core/ext/number_ext.dart';
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';
import 'package:intl/intl.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/core/core_widget.dart';
import 'package:pos/presentation/product/core/catalogue_edit.dart';

const _quantityMaxLength = 4;
const _priceMaxLength = 10;
const _lotNumberMaxLength = 20;
const _dateMaxLength = 10;

class ProductStockWidget extends StatefulWidget {
  final ProductUnit unit;
  final ProductPrice price;
  final ProductStock? stock;
  final Function(ProductStock) onComplete;

  const ProductStockWidget({
    super.key,
    required this.unit,
    required this.price,
    required this.onComplete,
    this.stock,
  });

  /// Opens the form as a dialog. A tap on the barrier does not close it: the
  /// text typed would be lost.
  static void show(
    BuildContext context, {
    required ProductUnit unit,
    required ProductPrice price,
    required Function(ProductStock) onComplete,
    ProductStock? stock,
  }) {
    showCenterDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductStockWidget(
        unit: unit,
        price: price,
        stock: stock,
        onComplete: onComplete,
      ),
    );
  }

  @override
  State<StatefulWidget> createState() => _ProductStockWidgetState();
}

class _ProductStockWidgetState extends State<ProductStockWidget> {
  final _formKey = GlobalKey<FormState>();
  final _lotNumberController = TextEditingController();
  final _importController = TextEditingController();
  final _importDateController = TextEditingController();
  final _priceController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _expireDateController = TextEditingController();

  late CatalogueEdit<ProductStock> _viewModel;

  final _productRepo = sl<ProductRepository>();
  late StreamSubscription<String> _errors;
  late StreamSubscription<ProductStock> _completed;

  bool _loadingShown = false;

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onCompleted(ProductStock data) {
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
    _viewModel = CatalogueEdit<ProductStock>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _completed = _viewModel.completed.listen(_onCompleted);
    final stock = widget.stock;
    if (stock != null) {
      _importController.text = stock.import.toString();
      _importDateController.text = stock.importDate.formatDate();
      if (stock.price > 0) _priceController.text = stock.price.toString();
      if (stock.costPrice > 0) {
        _costPriceController.text = stock.costPrice.toString();
      }
      _expireDateController.text = stock.expireDate.formatDate();
      _lotNumberController.text = stock.lotNumber;
    } else {
      _importDateController.text = getCurrentDate().formatDate();
    }
    super.initState();
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _completed.cancel();
    _importController.dispose();
    _priceController.dispose();
    _costPriceController.dispose();
    _importDateController.dispose();
    _lotNumberController.dispose();
    _expireDateController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _selectDate(TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: controller.text.tryParseDate() ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null && picked != DateTime.now()) {
      controller.text = DateFormat('dd/MM/yyyy').format(picked);
    }
  }

  /// Blank means 0: the lot follows the unit's price or cost.
  double _moneyOrZero(TextEditingController controller) =>
      double.tryParse(controller.text.trim()) ?? 0;

  void _save() {
    final param = ProductStockParam(
      quantity: int.parse(_importController.text.trim()),
      importDate: _importDateController.text.toServerDate(),
      price: _moneyOrZero(_priceController),
      costPrice: _moneyOrZero(_costPriceController),
      lotNumber: _lotNumberController.text.trim(),
      expireDate: _expireDateController.text.toServerDate(),
      productId: widget.unit.productId,
      unitId: widget.unit.id,
    );
    final stock = widget.stock;
    if (stock != null) {
      _viewModel
          .run(() => _productRepo.updateProductStockById(stock.id, param));
    } else {
      _viewModel.run(() => _productRepo.addProductStock(param));
    }
  }

  @override
  Widget build(BuildContext context) {
    final stock = widget.stock;
    return AppFormDialogBody(
      title: stock == null
          ? 'เพิ่มสต็อก ร้านค้า'
          : 'แก้ไขสต็อก ${stock.importDate.formatDate()}',
      actionLabel: 'ยืนยัน',
      onAction: _save,
      onBack: () => Navigator.of(context).pop(),
      formKey: _formKey,
      danger: stock == null ? null : _buildDelete(stock),
      children: [
        Text(
          'ข้อมูลสต็อก "${widget.unit.unit}"',
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        ..._fields(),
      ],
    );
  }

  List<Widget> _fields() {
    return [
      TextFormField(
        inputFormatters: [
          LengthLimitingTextInputFormatter(_quantityMaxLength),
          ...wholeNumberFormatters,
        ],
        controller: _importController,
        readOnly: widget.stock != null,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'จำนวนที่นำเข้า',
          hint: 'โปรดระบุจำนวนที่นำเข้า',
        ),
        validator: (value) => FormValidators.wholeNumber(
          value,
          label: 'จำนวนที่นำเข้า',
          min: 1,
        ),
      ),
      _dateField(
        controller: _importDateController,
        label: 'วันที่นำเข้า',
        tooltip: Languages.of(context).pickImportDate,
      ),
      TextFormField(
        inputFormatters: [
          LengthLimitingTextInputFormatter(_priceMaxLength),
          ...moneyInputFormatters,
        ],
        controller: _priceController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'ราคาขายต่อหน่วย',
          hint: '฿${formatDouble(widget.price.price)} จากหน่วยนับ',
        ),
        validator: (value) =>
            FormValidators.optionalMoney(value, label: 'ราคาขายต่อหน่วย'),
      ),
      TextFormField(
        inputFormatters: [
          LengthLimitingTextInputFormatter(_priceMaxLength),
          ...moneyInputFormatters,
        ],
        controller: _costPriceController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'ราคาทุนต่อหน่วย',
          hint: '฿${formatDouble(widget.unit.costPrice)} จากหน่วยนับ',
        ),
        validator: (value) =>
            FormValidators.optionalMoney(value, label: 'ราคาทุนต่อหน่วย'),
      ),
      TextFormField(
        inputFormatters: [
          LengthLimitingTextInputFormatter(_lotNumberMaxLength)
        ],
        controller: _lotNumberController,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'หมายเลขล็อต',
          hint: 'โปรดระบุหมายเลขล็อต',
        ),
      ),
      _dateField(
        controller: _expireDateController,
        label: 'วันหมดอายุ',
        tooltip: Languages.of(context).pickExpiryDate,
      ),
    ];
  }

  Widget _dateField({
    required TextEditingController controller,
    required String label,
    required String tooltip,
  }) {
    return TextFormField(
      inputFormatters: [
        LengthLimitingTextInputFormatter(_dateMaxLength),
        DateFormatter(),
      ],
      controller: controller,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      decoration: appFieldDecoration(
        context,
        label: label,
        hint: 'โปรดระบุ$label',
        suffix: IconButton(
          tooltip: tooltip,
          icon: const Icon(Icons.calendar_today),
          splashRadius: 20,
          color: Theme.of(context).colorScheme.primary,
          onPressed: () => _selectDate(controller),
        ),
      ),
      validator: (value) {
        final missing = FormValidators.required(value, label);
        if (missing != null) return missing;
        return value!.trim().tryParseDate() == null
            ? 'รูปแบบวันที่ไม่ถูกต้อง'
            : null;
      },
    );
  }

  Widget _buildDelete(ProductStock stock) {
    return TextButton(
      onPressed: () {
        showConfirmDialog(
          context,
          'ยืนยันการลบสต็อกสินค้า ${stock.importDate.formatDate()}',
          () {
            _viewModel.run(() => _productRepo.removeProductStockById(stock.id));
          },
        );
      },
      style: TextButton.styleFrom(
        foregroundColor: CustomColor.error,
        minimumSize: const Size.fromHeight(48),
      ),
      child: const Text(
        'ลบสต็อกสินค้า',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
