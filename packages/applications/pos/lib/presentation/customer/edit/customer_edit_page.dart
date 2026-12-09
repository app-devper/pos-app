import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:design_system/design_system.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/presentation/customer/core/customer_form_fields.dart';
import 'package:pos/presentation/customer/edit/customer_edit_view_model.dart';

class CustomerEditPage extends StatefulWidget {
  final Customer customer;
  final Function() onBack;
  final Function() onEdit;
  final Function() onRemove;

  const CustomerEditPage({
    super.key,
    required this.customer,
    required this.onBack,
    required this.onEdit,
    required this.onRemove,
  });

  @override
  State<StatefulWidget> createState() => _CustomerEditPageState();
}

class _CustomerEditPageState extends State<CustomerEditPage> {
  final _formKey = GlobalKey<FormState>();

  /// Filled from the customer, its type included: the type picks the
  /// customer's prices, so an edit must not reset it.
  late final _fields =
      CustomerFormFields(type: findCustomerType(widget.customer.type))
        ..name.text = widget.customer.name
        ..address.text = widget.customer.address
        ..phone.text = widget.customer.phone
        ..email.text = widget.customer.email;

  late CustomerEditViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Customer> _updated;
  late StreamSubscription<Customer> _removed;

  bool _loadingShown = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CustomerEditViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _updated = _viewModel.updated.listen((_) => widget.onEdit());
    _removed = _viewModel.removed.listen((_) => widget.onRemove());
  }

  void _showError(String message) {
    showAlertDialog(context, message, () {});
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
    _fields.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormPage(
      title: widget.customer.name,
      actionLabel: "ยืนยัน",
      onAction: () =>
          _viewModel.updateCustomerById(widget.customer.id, _fields.toParam()),
      onBack: widget.onBack,
      formKey: _formKey,
      danger: _buildDelete(),
      children: _fields.sections(context, () => setState(() {})),
    );
  }

  Widget _buildDelete() {
    return TextButton(
      onPressed: () => _showRemoveConfirm(context),
      style: TextButton.styleFrom(
        foregroundColor: CustomColor.error,
        minimumSize: const Size.fromHeight(48),
      ),
      child: const Text(
        "ลบลูกค้า",
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showRemoveConfirm(BuildContext context) {
    showConfirmDialog(context, "ต้องการลบลูกค้าใช่หรือไม่?", () {
      _viewModel.removeCustomerById(widget.customer.id);
    });
  }
}
