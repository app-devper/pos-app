import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/supplier/param.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/supplier/edit/supplier_edit_view_model.dart';

class SupplierEditPage extends StatefulWidget {
  final Supplier supplier;

  const SupplierEditPage({super.key, required this.supplier});

  @override
  State<StatefulWidget> createState() => _SupplierEditPageState();
}

class _SupplierEditPageState extends State<SupplierEditPage> {
  final _formKey = GlobalKey<FormState>();

  late final _nameEditingController =
      TextEditingController(text: widget.supplier.name);
  late final _addressEditingController =
      TextEditingController(text: widget.supplier.address);
  // An older supplier saved without an address can still be edited.
  late final bool _addressRequired =
      widget.supplier.address.trim().isNotEmpty;
  late final _phoneEditingController =
      TextEditingController(text: widget.supplier.phone);
  late final _taxIdEditingController =
      TextEditingController(text: widget.supplier.taxId);

  late CustomSnackBar _snackBar;

  late SupplierEditViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Supplier> _updated;
  late StreamSubscription<Supplier> _removed;

  bool _loadingShown = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<SupplierEditViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _updated = _viewModel.updated.listen(_onUpdated);
    _removed = _viewModel.removed.listen(_onRemoved);
  }

  void _showError(String message) {
    _snackBar.hideAll();
    _snackBar.showErrorSnackBar(message);
  }

  void _onUpdated(Supplier supplier) {
    _snackBar.hideAll();
    _snackBar.showSnackBar(
        text: Languages.of(context).savedNamed(supplier.name));
  }

  void _onRemoved(Supplier supplier) {
    Navigator.pop(context, supplier);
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
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _updated.cancel();
    _removed.cancel();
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
        title: Languages.of(context).supplierEditTitle,
        actionLabel: 'ยืนยัน',
        onAction: () => _viewModel.updateSupplierById(
            widget.supplier.id, _getSupplierParam()),
        onBack: () => Navigator.maybePop(context),
        formKey: _formKey,
        danger: _buildDelete(context),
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
                decoration: appFieldDecoration(
                  context,
                  label: _addressRequired ? 'ที่อยู่*' : 'ที่อยู่',
                ),
                validator: (value) => _addressRequired
                    ? FormValidators.required(value, 'ที่อยู่')
                    : null,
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

  Widget _buildDelete(BuildContext context) {
    return TextButton(
      onPressed: () => _showRemoveConfirm(context, widget.supplier),
      style: TextButton.styleFrom(
        foregroundColor: CustomColor.error,
        minimumSize: const Size.fromHeight(48),
      ),
      child: Text(
        Languages.of(context).deleteSupplier,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showRemoveConfirm(BuildContext context, Supplier data) {
    showConfirmDialog(context, "ต้องการลบร้านค้าใช่หรือไม่?", () {
      _viewModel.removeSupplierById(data.id);
    });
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
