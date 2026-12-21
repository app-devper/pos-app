import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';

// Project imports:
import 'package:pos/domain/model/category/category_catalogue.dart';
import 'package:pos/presentation/core/readable_option.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/product/param.dart';
import 'product_add_view_model.dart';

class ProductAddPage extends StatefulWidget {
  final Function() onBack;
  final Function() onAdd;

  const ProductAddPage({
    super.key,
    required this.onBack,
    required this.onAdd,
  });

  @override
  State<StatefulWidget> createState() => _ProductAddPageState();
}

class _ProductAddPageState extends State<ProductAddPage> {
  final _formKey = GlobalKey<FormState>();

  final _serialNumberEditingController = TextEditingController();
  final _nameEditingController = TextEditingController();
  final _descriptionEditingController = TextEditingController();
  final _priceEditingController = TextEditingController();
  final _unitEditingController = TextEditingController();
  final _costPriceEditingController = TextEditingController();
  final _minStockEditingController = TextEditingController();

  final _serialNumberNode = FocusNode();

  late ProductAddViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Product> _created;
  late StreamSubscription<String> _serialNumbers;

  // The shop's categories, the default first.
  final List<ItemType> _categories = categoryCatalogue.options;
  late ItemType? _category = _categories.first;

  ItemType? _status = productStatus.first;
  final List<ItemType> _productStatus = productStatus;

  bool _loadingShown = false;

  /// What the form held when it opened: it is dirty once that changes.
  late String _baseline;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<ProductAddViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _created = _viewModel.created.listen(_onCreated);
    _serialNumbers = _viewModel.serialNumbers.listen(_onSerialNumber);
    _viewModel.getCategories();
    _baseline = _snapshot();
  }

  String _snapshot() => [
        _category?.type,
        _status?.type,
        _serialNumberEditingController.text,
        _nameEditingController.text,
        _descriptionEditingController.text,
        _priceEditingController.text,
        _unitEditingController.text,
        _costPriceEditingController.text,
        _minStockEditingController.text,
      ].join('\u0000');

  bool _isDirty() => !_saved && _snapshot() != _baseline;

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onCreated(Product product) {
    _saved = true;
    widget.onAdd();
  }

  void _onSerialNumber(String serialNumber) {
    _serialNumberEditingController.text = serialNumber;
    FocusScope.of(context).requestFocus(_serialNumberNode);
  }

  void _onStateChanged() {
    final state = _viewModel.state.value;
    if (state.saving && !_loadingShown) {
      _loadingShown = true;
      showLoadingDialog(context);
    } else if (!state.saving && _loadingShown) {
      _loadingShown = false;
      hideLoadingDialog(context);
    }
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _created.cancel();
    _serialNumbers.cancel();
    _serialNumberNode.dispose();
    for (final controller in [
      _serialNumberEditingController,
      _nameEditingController,
      _descriptionEditingController,
      _priceEditingController,
      _unitEditingController,
      _costPriceEditingController,
      _minStockEditingController,
    ]) {
      controller.dispose();
    }

    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormPage(
      title: 'เพิ่มสินค้า',
      actionLabel: 'เพิ่มสินค้า',
      onAction: () => _viewModel.addProduct(_getProductParam()),
      onBack: widget.onBack,
      formKey: _formKey,
      isDirty: _isDirty,
      children: [
        AppFormSection(
          title: 'ข้อมูลทั่วไป',
          subtitle: 'โปรดระบุข้อมูลสินค้า',
          children: _infoFields(),
        ),
        AppFormSection(
          title: 'ข้อมูลหน่วยนับ และการจำหน่าย',
          children: _unitFields(),
        ),
        AppFormSection(
          title: 'ข้อมูลสต็อกขั้นต่ำ',
          children: [_minStockField()],
        ),
      ],
    );
  }

  List<Widget> _infoFields() {
    return [
      DropdownButtonFormField<ItemType>(
        isExpanded: true,
        decoration: appFieldDecoration(
          context,
          label: 'ประเภทสินค้า',
          hint: 'โปรดเลือกประเภทสินค้า',
        ),
        initialValue: _category,
        onChanged: (value) => setState(() => _category = value),
        items: _categories.map((value) {
          return readableOption(value, value.name);
        }).toList(),
      ),
      TextFormField(
        inputFormatters: [LengthLimitingTextInputFormatter(50)],
        controller: _nameEditingController,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'ชื่อสินค้า',
          hint: 'โปรดระบุชื่อสินค้า',
        ),
        validator: (value) => FormValidators.required(value, 'ชื่อสินค้า'),
      ),
      TextFormField(
        inputFormatters: [LengthLimitingTextInputFormatter(100)],
        controller: _descriptionEditingController,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'คำอธิบายสินค้า',
          hint: 'โปรดระบุคำอธิบายสินค้า',
        ),
      ),
      DropdownButtonFormField<ItemType>(
        isExpanded: true,
        decoration: appFieldDecoration(
          context,
          label: 'การแสดงข้อมูลสินค้า',
          hint: 'โปรดเลือกการแสดงข้อมูลสินค้า',
        ),
        initialValue: _status,
        validator: (value) =>
            value == null ? 'กรุณาเลือกการแสดงข้อมูลสินค้า' : null,
        onChanged: (value) => setState(() => _status = value),
        items: _productStatus.map((value) {
          return readableOption(value, value.name);
        }).toList(),
      ),
    ];
  }

  List<Widget> _unitFields() {
    return [
      TextFormField(
        inputFormatters: [LengthLimitingTextInputFormatter(10)],
        controller: _unitEditingController,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'ชื่อหน่วยนับ',
          hint: 'โปรดระบุชื่อหน่วยนับ',
        ),
        validator: (value) => FormValidators.required(value, 'ชื่อหน่วยนับ'),
      ),
      _moneyField(
        controller: _priceEditingController,
        label: 'ราคาขายต่อหน่วย (ค่าเริ่มต้น)',
        messageLabel: 'ราคาขายต่อหน่วย',
      ),
      _moneyField(
        controller: _costPriceEditingController,
        label: 'ราคาทุนต่อหน่วย (ค่าเริ่มต้น)',
        messageLabel: 'ราคาทุนต่อหน่วย',
        optional: true,
      ),
      TextFormField(
        inputFormatters: [LengthLimitingTextInputFormatter(20)],
        focusNode: _serialNumberNode,
        controller: _serialNumberEditingController,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(
          context,
          label: 'บาร์โค้ด',
          hint: 'โปรดระบุบาร์โค้ด',
          suffix: IconButton(
            tooltip: 'สร้างบาร์โค้ด',
            icon: const Icon(Icons.auto_fix_high),
            onPressed: _viewModel.generateSerialNumber,
          ),
        ),
        validator: (value) => FormValidators.required(value, 'บาร์โค้ด'),
      ),
    ];
  }

  Widget _moneyField({
    required TextEditingController controller,
    required String label,
    required String messageLabel,
    bool optional = false,
  }) {
    return TextFormField(
      inputFormatters: [
        LengthLimitingTextInputFormatter(10),
        ...moneyInputFormatters,
      ],
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      decoration: appFieldDecoration(context, label: label),
      validator: (value) => optional
          ? FormValidators.optionalMoney(value, label: messageLabel)
          : FormValidators.money(value, label: messageLabel),
    );
  }

  /// Blank means no minimum (0); anything else must be a whole number.
  Widget _minStockField() {
    return TextFormField(
      inputFormatters: [
        LengthLimitingTextInputFormatter(10),
        ...wholeNumberFormatters,
      ],
      controller: _minStockEditingController,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.done,
      decoration: appFieldDecoration(context, label: 'สต็อกขั้นต่ำ', hint: '0'),
      validator: (value) => (value ?? '').trim().isEmpty
          ? null
          : FormValidators.wholeNumber(value, label: 'สต็อกขั้นต่ำ'),
    );
  }

  CreateProductParam _getProductParam() {
    final minStock = _minStockEditingController.text.trim();
    return CreateProductParam(
      name: _nameEditingController.text.trim(),
      nameEn: null,
      description: _descriptionEditingController.text.trim(),
      price: double.parse(_priceEditingController.text.trim()),
      costPrice: double.tryParse(_costPriceEditingController.text.trim()) ?? 0,
      unit: _unitEditingController.text.trim(),
      serialNumber: _serialNumberEditingController.text.trim(),
      category: _category?.type ?? "",
      status: _status?.type ?? "",
      minStock: minStock.isEmpty ? 0 : int.parse(minStock),
    );
  }
}
