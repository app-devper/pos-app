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
import 'package:pos/presentation/customer/add/customer_add_view_model.dart';
import 'package:pos/presentation/customer/core/customer_form_fields.dart';

class CustomerAddPage extends StatefulWidget {
  final Function() onBack;

  /// Called with the customer the server saved.
  final void Function(Customer customer) onAdd;

  const CustomerAddPage({
    super.key,
    required this.onBack,
    required this.onAdd,
  });

  @override
  State<StatefulWidget> createState() => _CustomerAddPageState();
}

class _CustomerAddPageState extends State<CustomerAddPage> {
  final _formKey = GlobalKey<FormState>();
  final _fields = CustomerFormFields(type: customerTypes.first);

  late CustomerAddViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Customer> _created;

  bool _loadingShown = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CustomerAddViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _created = _viewModel.created.listen(widget.onAdd);
  }

  void _showError(String message) {
    showAlertDialog(context, message, () {});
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
    _fields.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormPage(
      title: "เพิ่มลูกค้า",
      actionLabel: "ยืนยัน",
      onAction: () => _viewModel.createCustomer(_fields.toParam()),
      onBack: widget.onBack,
      formKey: _formKey,
      children: _fields.sections(context, () => setState(() {})),
    );
  }
}
