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
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/product/request_drug_info.dart';
import 'product_delete_question.dart';
import 'product_edit_view_model.dart';

class ProductEditPage extends StatefulWidget {
  final Product product;
  final Function() onBack;
  final Function() onEdit;
  final Function() onRemove;

  const ProductEditPage({
    super.key,
    required this.product,
    required this.onBack,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  State<StatefulWidget> createState() => _ProductEditPageState();
}

class _ProductEditPageState extends State<ProductEditPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameEditingController = TextEditingController();
  final _descriptionEditingController = TextEditingController();
  final _minStockEditingController = TextEditingController();
  final _genericNameController = TextEditingController();
  final _drugTypeController = TextEditingController();
  final _dosageFormController = TextEditingController();
  final _strengthController = TextEditingController();
  final _indicationController = TextEditingController();
  final _dosageController = TextEditingController();
  final _sideEffectsController = TextEditingController();
  final _contraindicationsController = TextEditingController();
  final _storageConditionController = TextEditingController();
  final _manufacturerController = TextEditingController();
  final _registrationNoController = TextEditingController();
  final _drugRegistrationsController = TextEditingController();

  bool _isControlled = false;

  late ProductEditViewModel _viewModel;

  ItemType? _category;
  // The shop's categories, the default first; set again with the product,
  // from the same list as its category.
  List<ItemType> _categories = categoryCatalogue.options;

  ItemType? _status;
  final List<ItemType> _productStatus = productStatus;

  bool _loadingShown = false;

  /// What the form held once the product loaded: it is dirty once that
  /// changes.
  late String _baseline;
  bool _saved = false;

  /// The product as just loaded: its stock decides what a delete asks.
  Product? _loaded;

  final _subscriptions = <StreamSubscription<void>>[];

  @override
  void initState() {
    super.initState();
    _viewModel = sl<ProductEditViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _subscriptions.addAll([
      _viewModel.loaded.listen(_onLoaded),
      _viewModel.updated.listen((_) {
        _saved = true;
        widget.onEdit();
      }),
      _viewModel.removed.listen((_) {
        _saved = true;
        widget.onRemove();
      }),
      _viewModel.errors.listen(_showError),
    ]);
    // After the first frame: the load raises the loading dialog, and showing
    // a dialog from inside initState trips a framework assertion — which is
    // what kept this form from appearing when it was pushed as a route.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.getProductById(widget.product.id);
    });
    _setupProduct(widget.product);
    _baseline = _snapshot();
  }

  List<TextEditingController> get _controllers => [
        _nameEditingController,
        _descriptionEditingController,
        _minStockEditingController,
        _genericNameController,
        _drugTypeController,
        _dosageFormController,
        _strengthController,
        _indicationController,
        _dosageController,
        _sideEffectsController,
        _contraindicationsController,
        _storageConditionController,
        _manufacturerController,
        _registrationNoController,
        _drugRegistrationsController,
      ];

  String _snapshot() => [
        _category?.type,
        _status?.type,
        _isControlled,
        ..._controllers.map((c) => c.text),
      ].join('\u0000');

  bool _isDirty() => !_saved && _snapshot() != _baseline;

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

  /// A refetch that lands after the user started typing must not overwrite
  /// their edits: it only refreshes [_loaded], and the baseline stays.
  void _onLoaded(Product product) {
    if (_isDirty()) {
      setState(() => _loaded = product);
      return;
    }
    setState(() {
      _loaded = product;
      final choices = categoryCatalogue.choicesFor(product.category);
      _categories = choices.options;
      _category = choices.selected;
      _status = findProductStatus(product.status);
    });
    _setupProduct(product);
    _baseline = _snapshot();
  }

  /// This used to be `consumeError()` and nothing else: a failed save cleared
  /// the error and told the user nothing, so the form sat there looking as if
  /// it had gone through.
  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: CustomColor.error,
      ),
    );
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _viewModel.state.removeListener(_onStateChanged);
    for (final controller in _controllers) {
      controller.dispose();
    }

    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormPage(
      title: widget.product.name,
      actionLabel: 'ยืนยัน',
      onAction: () =>
          _viewModel.updateProductById(widget.product.id, _getProductParam()),
      onBack: widget.onBack,
      formKey: _formKey,
      isDirty: _isDirty,
      danger: _buildDelete(),
      children: [
        AppFormSection(
          title: 'ข้อมูลทั่วไป',
          subtitle: 'โปรดระบุข้อมูลสินค้า',
          children: _infoFields(),
        ),
        AppFormSection(
          title: 'ข้อมูลสต็อกขั้นต่ำ',
          children: [_minStockField()],
        ),
        AppFormSection(title: 'ข้อมูลยา', children: _drugInfoFields()),
        AppFormSection(
          title: 'ทะเบียนยา',
          children: [
            TextFormField(
              controller: _drugRegistrationsController,
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.done,
              decoration: appFieldDecoration(
                context,
                label: 'ทะเบียนยา (คั่นด้วยเครื่องหมาย ,)',
                hint: 'เช่น KHY9, KHY10',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDelete() {
    return TextButton(
      onPressed: () => _showConfirmDialog(context),
      style: TextButton.styleFrom(
        foregroundColor: CustomColor.error,
        minimumSize: const Size.fromHeight(48),
      ),
      child: const Text(
        'ลบสินค้า',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _minStockField() {
    return TextFormField(
      inputFormatters: [
        LengthLimitingTextInputFormatter(10),
        ...wholeNumberFormatters,
      ],
      controller: _minStockEditingController,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.next,
      decoration: appFieldDecoration(context, label: 'สต็อกขั้นต่ำ', hint: '0'),
      validator: (value) =>
          FormValidators.wholeNumber(value, label: 'สต็อกขั้นต่ำ'),
    );
  }

  void _setupProduct(Product product) {
    _nameEditingController.text = product.name;
    _descriptionEditingController.text = product.description ?? "";
    _minStockEditingController.text = product.minStock.toString();
    _drugRegistrationsController.text = product.drugRegistrations.join(', ');
    final drugInfo = product.drugInfo;
    if (drugInfo != null) {
      _genericNameController.text = drugInfo.genericName ?? '';
      _drugTypeController.text = drugInfo.drugType ?? '';
      _dosageFormController.text = drugInfo.dosageForm ?? '';
      _strengthController.text = drugInfo.strength ?? '';
      _indicationController.text = drugInfo.indication ?? '';
      _dosageController.text = drugInfo.dosage ?? '';
      _sideEffectsController.text = drugInfo.sideEffects ?? '';
      _contraindicationsController.text = drugInfo.contraindications ?? '';
      _storageConditionController.text = drugInfo.storageCondition ?? '';
      _manufacturerController.text = drugInfo.manufacturer ?? '';
      _registrationNoController.text = drugInfo.registrationNo ?? '';
      _isControlled = drugInfo.isControlled ?? false;
    }
  }

  List<Widget> _infoFields() {
    return [
      DropdownButtonFormField<ItemType>(
        // A long option at a large text size shortens instead of
        // overflowing the field.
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
        keyboardType: TextInputType.text,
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
        keyboardType: TextInputType.text,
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
        onChanged: (value) => setState(() => _status = value),
        items: _productStatus.map((value) {
          return readableOption(value, value.name);
        }).toList(),
      ),
    ];
  }

  List<Widget> _drugInfoFields() {
    return [
      TextFormField(
        controller: _genericNameController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration:
            appFieldDecoration(context, label: 'ชื่อสามัญ (Generic Name)'),
      ),
      TextFormField(
        controller: _drugTypeController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(context, label: 'ประเภทยา (Drug Type)'),
      ),
      TextFormField(
        controller: _dosageFormController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration:
            appFieldDecoration(context, label: 'รูปแบบยา (Dosage Form)'),
      ),
      TextFormField(
        controller: _strengthController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(context, label: 'ความแรง (Strength)'),
      ),
      TextFormField(
        controller: _indicationController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration:
            appFieldDecoration(context, label: 'ข้อบ่งใช้ (Indication)'),
      ),
      TextFormField(
        controller: _dosageController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(context, label: 'ขนาดยา (Dosage)'),
      ),
      TextFormField(
        controller: _sideEffectsController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration:
            appFieldDecoration(context, label: 'ผลข้างเคียง (Side Effects)'),
      ),
      TextFormField(
        controller: _contraindicationsController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(context,
            label: 'ข้อห้ามใช้ (Contraindications)'),
      ),
      TextFormField(
        controller: _storageConditionController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration: appFieldDecoration(context, label: 'เงื่อนไขการเก็บรักษา'),
      ),
      TextFormField(
        controller: _manufacturerController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration:
            appFieldDecoration(context, label: 'ผู้ผลิต (Manufacturer)'),
      ),
      TextFormField(
        controller: _registrationNoController,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.next,
        decoration:
            appFieldDecoration(context, label: 'เลขทะเบียน (Registration No)'),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('ยาควบคุม (Controlled)'),
        value: _isControlled,
        onChanged: (value) => setState(() => _isControlled = value),
      ),
    ];
  }

  List<TextEditingController> get _drugControllers => [
        _genericNameController,
        _drugTypeController,
        _dosageFormController,
        _strengthController,
        _indicationController,
        _dosageController,
        _sideEffectsController,
        _contraindicationsController,
        _storageConditionController,
        _manufacturerController,
        _registrationNoController,
      ];

  /// The product as last read. pos-api overwrites every field with what it is
  /// sent, so what the form does not show is sent back as it was.
  Product get _held => _loaded ?? widget.product;

  RequestDrugInfo? _getDrugInfo() {
    final interactions = _held.drugInfo?.drugInteractions;
    final hasData = _drugControllers.any((c) => c.text.trim().isNotEmpty) ||
        _isControlled ||
        (interactions?.isNotEmpty ?? false);
    if (!hasData) return null;
    return RequestDrugInfo(
      genericName: _genericNameController.text.trim(),
      drugType: _drugTypeController.text.trim(),
      dosageForm: _dosageFormController.text.trim(),
      strength: _strengthController.text.trim(),
      indication: _indicationController.text.trim(),
      dosage: _dosageController.text.trim(),
      sideEffects: _sideEffectsController.text.trim(),
      contraindications: _contraindicationsController.text.trim(),
      storageCondition: _storageConditionController.text.trim(),
      manufacturer: _manufacturerController.text.trim(),
      registrationNo: _registrationNoController.text.trim(),
      isControlled: _isControlled,
      drugInteractions: interactions,
    );
  }

  List<String> _getDrugRegistrations() {
    final text = _drugRegistrationsController.text.trim();
    if (text.isEmpty) return [];
    return text
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  ProductParam _getProductParam() {
    return ProductParam(
      name: _nameEditingController.text.trim(),
      nameEn: _held.nameEn,
      description: _descriptionEditingController.text.trim(),
      price: 0,
      costPrice: 0,
      quantity: 0,
      unit: "",
      serialNumber: "",
      lotNumber: null,
      category: _category?.type ?? "",
      expireDate: null,
      receiveId: null,
      status: _status?.type ?? "",
      minStock: int.parse(_minStockEditingController.text.trim()),
      drugInfo: _getDrugInfo(),
      drugRegistrations: _getDrugRegistrations(),
    );
  }

  void _showConfirmDialog(BuildContext context) {
    final product = _held;
    showConfirmDialog(context, productDeleteQuestion(product), () {
      _viewModel.removeProductById(widget.product.id);
    });
  }
}
