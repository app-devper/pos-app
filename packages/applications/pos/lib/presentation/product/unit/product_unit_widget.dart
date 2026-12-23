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
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'package:pos/presentation/product/core/catalogue_edit.dart';
import 'package:pos/presentation/product/unit/product_volume_unit_widget.dart';

const _unitNameMaxLength = 10;
const _sizeMaxLength = 3;
const _moneyMaxLength = 10;
const _barcodeMaxLength = 20;
const _volumeUnitDialogSize = 320.0;
const _volumeUnitDialogHeight = 400.0;

/// The tap area of the unit shown at the end of the volume field.
const double _unitButtonSize = 40;

class ProductUnitWidget extends StatefulWidget {
  /// The Product the Unit belongs to. Adding a Unit has no [unit] to read it
  /// from: it used to read `unit!.productId` and crash.
  final String productId;
  final ProductUnit? unit;
  final Function(ProductUnit) onComplete;

  /// The Product's main Unit: pos-api keeps its name and size, and never
  /// removes it.
  final bool isMain;

  /// The Unit holds Stock, counted in its size: pos-api keeps the size.
  final bool sizeFixed;

  const ProductUnitWidget({
    super.key,
    required this.productId,
    this.unit,
    required this.onComplete,
    this.isMain = false,
    this.sizeFixed = false,
  });

  /// Opens the form as a dialog. A tap on the barrier does not close it: the
  /// text typed would be lost.
  static void show(
    BuildContext context, {
    required String productId,
    required Function(ProductUnit) onComplete,
    ProductUnit? unit,
    bool isMain = false,
    bool sizeFixed = false,
  }) {
    showCenterDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductUnitWidget(
        productId: productId,
        unit: unit,
        onComplete: onComplete,
        isMain: isMain,
        sizeFixed: sizeFixed,
      ),
    );
  }

  @override
  State<StatefulWidget> createState() => _ProductUnitWidgetState();
}

class _ProductUnitWidgetState extends State<ProductUnitWidget> {
  final _formKey = GlobalKey<FormState>();

  final _unitController = TextEditingController();
  final _sizeController = TextEditingController();
  final _costPriceController = TextEditingController();
  final _volumeController = TextEditingController();
  final _barcodeController = TextEditingController();

  /// A new Unit's General price. pos-api creates it with the Unit, in one
  /// transaction, and refuses a Unit without one: the form sent none.
  final _priceController = TextEditingController();

  String _volumeUnit = 'ml';

  late CatalogueEdit<ProductUnit> _viewModel;

  final _productRepo = sl<ProductRepository>();
  late StreamSubscription<String> _errors;
  late StreamSubscription<ProductUnit> _completed;

  bool _loadingShown = false;

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onCompleted(ProductUnit data) {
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
    _viewModel = CatalogueEdit<ProductUnit>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _completed = _viewModel.completed.listen(_onCompleted);
    final unit = widget.unit;
    if (unit != null) {
      _sizeController.text = unit.size.toString();
      _unitController.text = unit.unit;
      _costPriceController.text = unit.costPrice.toString();
      _volumeController.text = unit.volume == 0 ? '' : unit.volume.toString();
      _barcodeController.text = unit.barcode;
      if (unit.volumeUnit.isNotEmpty) _volumeUnit = unit.volumeUnit;
    }
    super.initState();
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _completed.cancel();
    _viewModel.dispose();
    _unitController.dispose();
    _sizeController.dispose();
    _costPriceController.dispose();
    _barcodeController.dispose();
    _volumeController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  void _save() {
    final volume = _volumeController.text.trim();
    final adding = widget.unit == null;
    final param = ProductUnitParam(
      price: adding ? double.parse(_priceController.text.trim()) : 0,
      unit: _unitController.text.trim(),
      size: int.parse(_sizeController.text.trim()),
      costPrice: double.parse(_costPriceController.text.trim()),
      volume: volume.isEmpty ? 0 : double.parse(volume),
      barcode: _barcodeController.text.trim(),
      productId: widget.productId,
      volumeUnit: _volumeUnit,
    );
    final unit = widget.unit;
    if (unit != null) {
      _viewModel.run(() => _productRepo.updateProductUnitById(unit.id, param));
    } else {
      _viewModel.run(() => _productRepo.addProductUnit(param));
    }
  }

  bool get _sizeFixed =>
      widget.isMain || widget.sizeFixed || widget.unit?.size == 1;

  @override
  Widget build(BuildContext context) {
    final unit = widget.unit;
    return AppFormDialogBody(
      title: unit == null ? 'เพิ่มหน่วยนับใหม่' : 'แก้ไขหน่วยนับ ${unit.unit}',
      actionLabel: 'ยืนยัน',
      onAction: _save,
      onBack: () => Navigator.of(context).pop(),
      formKey: _formKey,
      danger: unit != null && unit.size != 1 && !widget.isMain
          ? _buildDelete(unit)
          : null,
      children: [
        Text(
          'โปรดระบุข้อมูลหน่วยนับของสินค้า',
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
        inputFormatters: [LengthLimitingTextInputFormatter(_unitNameMaxLength)],
        controller: _unitController,
        readOnly: widget.isMain,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'ชื่อหน่วยนับ',
          hint: 'โปรดระบุชื่อหน่วยนับ',
        ),
        validator: (value) => FormValidators.required(value, 'ชื่อหน่วยนับ'),
      ),
      TextFormField(
        inputFormatters: [
          LengthLimitingTextInputFormatter(_sizeMaxLength),
          ...wholeNumberFormatters,
        ],
        controller: _sizeController,
        readOnly: _sizeFixed,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(context, label: 'ขนาดบรรจุ'),
        validator: (value) =>
            FormValidators.wholeNumber(value, label: 'ขนาดบรรจุ', min: 1),
      ),
      TextFormField(
        inputFormatters: [
          LengthLimitingTextInputFormatter(_moneyMaxLength),
          ...moneyInputFormatters,
        ],
        controller: _costPriceController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'ราคาทุนต่อหน่วย',
          hint: 'โปรดระบุราคาทุนต่อหน่วย',
        ),
        validator: (value) =>
            FormValidators.money(value, label: 'ราคาทุนต่อหน่วย'),
      ),
      if (widget.unit == null)
        TextFormField(
          inputFormatters: [
            LengthLimitingTextInputFormatter(_moneyMaxLength),
            ...moneyInputFormatters,
          ],
          controller: _priceController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textInputAction: TextInputAction.next,
          decoration: appFieldDecoration(
            context,
            label: 'ราคาขายต่อหน่วย',
            hint: 'ราคาลูกค้าทั่วไป',
          ),
          validator: (value) =>
              FormValidators.money(value, label: 'ราคาขายต่อหน่วย'),
        ),
      TextFormField(
        inputFormatters: [
          LengthLimitingTextInputFormatter(_moneyMaxLength),
          ...moneyInputFormatters,
        ],
        controller: _volumeController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'ปริมาณหรือน้ำหนัก',
          suffix: SizedBox(
            width: _unitButtonSize,
            height: _unitButtonSize,
            child: InkWell(
              onTap: _showVolumeUnitDialog,
              child: Center(
                child: Text(
                  _volumeUnit,
                  style:
                      TextStyle(color: Theme.of(context).colorScheme.primary),
                ),
              ),
            ),
          ),
        ),
        validator: (value) => (value ?? '').trim().isEmpty
            ? null
            : FormValidators.money(value, label: 'ปริมาณ'),
      ),
      TextFormField(
        inputFormatters: [LengthLimitingTextInputFormatter(_barcodeMaxLength)],
        controller: _barcodeController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.done,
        decoration: appFieldDecoration(
          context,
          label: 'บาร์โค้ด',
          hint: 'โปรดระบุบาร์โค้ด',
        ),
        validator: (value) => FormValidators.required(value, 'บาร์โค้ด'),
      ),
    ];
  }

  Widget _buildDelete(ProductUnit unit) {
    return TextButton(
      onPressed: () {
        showConfirmDialog(context, 'ยืนยันการลบหน่วยนับ ${unit.unit}', () {
          _viewModel.run(() => _productRepo.removeProductUnitById(unit.id));
        });
      },
      style: TextButton.styleFrom(
        foregroundColor: CustomColor.error,
        minimumSize: const Size.fromHeight(48),
      ),
      child: Text(
        'ลบหน่วยนับ ${unit.unit}',
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showVolumeUnitDialog() {
    showCenterDialog(
      context: context,
      minWidth: _volumeUnitDialogSize,
      minHeight: _volumeUnitDialogHeight,
      maxHeight: _volumeUnitDialogHeight,
      maxWidth: _volumeUnitDialogSize,
      builder: (context) {
        return ProductVolumeUnitWidget(
          unit: _volumeUnit,
          onSelected: (value) {
            setState(() {
              _volumeUnit = value;
            });
          },
        );
      },
    );
  }
}
