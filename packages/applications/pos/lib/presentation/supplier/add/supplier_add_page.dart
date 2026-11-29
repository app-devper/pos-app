import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/domain/model/supplier/param.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/supplier/add/supplier_add_view_model.dart';

class SupplierAddPage extends StatefulWidget {
  const SupplierAddPage({super.key});

  @override
  State<StatefulWidget> createState() => _SupplierAddPageState();
}

class _SupplierAddPageState extends State<SupplierAddPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameEditingController = TextEditingController();
  final _addressEditingController = TextEditingController();
  final _phoneEditingController = TextEditingController();
  final _taxIdEditingController = TextEditingController();

  late CustomSnackBar _snackBar;
  late SupplierAddViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Supplier> _created;

  bool _loadingShown = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<SupplierAddViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _created = _viewModel.created.listen(_onCreated);
  }

  void _showError(String message) {
    _snackBar.hideAll();
    _snackBar.showErrorSnackBar(message);
  }

  /// The form stays open for the next supplier, emptied and with no errors.
  void _onCreated(Supplier supplier) {
    _snackBar.hideAll();
    _snackBar.showSnackBar(
        text: Languages.of(context).addedNamed(supplier.name));
    _formKey.currentState?.reset();
    for (final controller in [
      _nameEditingController,
      _addressEditingController,
      _phoneEditingController,
      _taxIdEditingController,
    ]) {
      controller.clear();
    }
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
    _nameEditingController.dispose();
    _addressEditingController.dispose();
    _phoneEditingController.dispose();
    _taxIdEditingController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _snackBar = CustomSnackBar(key: const Key("snackbar"), context: context);
    return Scaffold(
      body: AppFormPage(
        title: Languages.of(context).supplierAddTitle,
        actionLabel: 'ยืนยัน',
        onAction: () => _viewModel.createSupplier(_getSupplierParam()),
        onBack: () => Navigator.maybePop(context),
        formKey: _formKey,
        children: [
          AppFormSection(
            title: 'ข้อมูลผู้ขาย',
            subtitle: 'โปรดระบุชื่อและที่อยู่ของผู้ขาย',
            children: [
              TextFormField(
                controller: _nameEditingController,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.next,
                decoration: appFieldDecoration(context, label: 'ชื่อผู้ขาย*'),
                validator: (value) =>
                    FormValidators.required(value, 'ชื่อผู้ขาย'),
              ),
              TextFormField(
                controller: _addressEditingController,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.next,
                minLines: 2,
                maxLines: 3,
                decoration: appFieldDecoration(context, label: 'ที่อยู่*'),
                validator: (value) => FormValidators.required(value, 'ที่อยู่'),
              ),
            ],
          ),
          AppFormSection(
            title: 'การติดต่อและภาษี',
            children: [
              TextFormField(
                controller: _phoneEditingController,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                decoration: appFieldDecoration(context, label: 'เบอร์โทร'),
              ),
              TextFormField(
                controller: _taxIdEditingController,
                keyboardType: TextInputType.text,
                textInputAction: TextInputAction.done,
                decoration: appFieldDecoration(context,
                    label: 'เลขประจำตัวผู้เสียภาษี'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  SupplierParam _getSupplierParam() {
    return SupplierParam(
      name: _nameEditingController.text.trim(),
      address: _addressEditingController.text.trim(),
      phone: _phoneEditingController.text.trim(),
      taxId: _taxIdEditingController.text.trim(),
    );
  }
}
