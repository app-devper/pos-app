import 'package:design_system/theme/radius.dart';
import 'package:design_system/theme/color.dart';
import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:design_system/widgets/title_bar.dart';

import 'package:design_system/widgets/page_container.dart';

// Project imports:
import 'package:pos/presentation/core/readable_option.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/domain/model/customer/param.dart';
import 'package:pos/presentation/constants.dart';
import 'package:pos/presentation/core/core_widget.dart';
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

  final _nameEditingController = TextEditingController();
  final _addressEditingController = TextEditingController();
  final _phoneEditingController = TextEditingController();
  final _emailEditingController = TextEditingController();

  final _nameNode = FocusNode();
  final _addressNode = FocusNode();
  final _phoneNode = FocusNode();
  final _emailNode = FocusNode();

  late CustomerEditViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Customer> _updated;
  late StreamSubscription<Customer> _removed;

  ItemType? _customer;
  final List<ItemType> _customers = customerTypes;

  bool _loadingShown = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CustomerEditViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _updated = _viewModel.updated.listen(_onUpdated);
    _removed = _viewModel.removed.listen(_onRemoved);
    _setupData(widget.customer);
  }

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onUpdated(Customer customer) {
    widget.onEdit();
  }

  void _onRemoved(Customer customer) {
    widget.onRemove();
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
    _nameNode.dispose();
    _addressNode.dispose();
    _phoneNode.dispose();
    _emailNode.dispose();

    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TitleBar(
          title: widget.customer.name,
          onBack: () {
            widget.onBack();
          },
          action: "ยืนยัน",
          onAction: () {
            if (_formKey.currentState!.validate()) {
              _viewModel.updateCustomerById(
                  widget.customer.id, _getCustomerParam());
            }
          },
        ),
        const Divider(height: 1),
        Expanded(
          child: _buildBody(),
        )
      ],
    );
  }

  /// Fills the form from [data], its type included: the type picks the
  /// customer's prices, so an edit must not reset it.
  void _setupData(Customer data) {
    _customer = findCustomerType(data.type);
    _nameEditingController.text = data.name;
    _addressEditingController.text = data.address;
    _emailEditingController.text = data.email;
    _phoneEditingController.text = data.phone;
  }

  Widget _buildBody() {
    return SingleChildScrollView(
      child: PageContainer(
        maxWidth: 640,
        padding: const EdgeInsets.all(defaultPagePadding),
        child: Column(
          children: <Widget>[
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'ข้อมูลทั่วไป',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: AppColors.of(context).textPrimary,
                      ),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'โปรดระบุข้อมูลลูกค้า',
                      style: TextStyle(
                        fontSize: 16,
                        color: AppColors.of(context)
                            .textPrimary
                            .withValues(alpha: 0.6),
                      ),
                    ),
                    const SizedBox(height: 32),
                    _buildForm(),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 60),
            TextButton(
              onPressed: () => _showRemoveConfirm(context, widget.customer),
              child: const Text(
                "ลบลูกค้า",
                style: TextStyle(
                  color: CustomColor.error,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Form _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        children: <Widget>[
          DropdownButtonFormField<ItemType>(
            isExpanded: true,
            validator: (value) {
              return value == null ? 'โปรดเลือกประเภทลูกค้า' : null;
            },
            decoration: buildInputDecoration(
              context: context,
              labelText: 'ประเภทลูกค้า',
              hintText: 'โปรดเลือกประเภทลูกค้า',
            ),
            initialValue: _customer,
            onChanged: (value) {
              setState(() {
                _customer = value;
              });
            },
            items: _customers.map((ItemType value) {
              return readableOption(value, value.name);
            }).toList(),
          ),
          const SizedBox(height: 16),
          TextFormField(
            inputFormatters: [
              LengthLimitingTextInputFormatter(50),
            ],
            focusNode: _nameNode,
            controller: _nameEditingController,
            keyboardType: TextInputType.text,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: buildInputDecoration(
              context: context,
              labelText: 'ชื่อลูกค้า',
              hintText: 'โปรดระบุชื่อลูกค้า',
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'โปรดระบุชื่อลูกค้า';
              }
              return null;
            },
          ),
          const SizedBox(height: 16),
          TextFormField(
            inputFormatters: [
              LengthLimitingTextInputFormatter(100),
            ],
            focusNode: _addressNode,
            controller: _addressEditingController,
            minLines: 2,
            maxLines: 2,
            keyboardType: TextInputType.text,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            textAlignVertical: TextAlignVertical.top,
            decoration: buildInputDecoration(
              context: context,
              labelText: 'ที่อยู่',
              hintText: 'โปรดระบุที่อยู่',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            inputFormatters: [
              LengthLimitingTextInputFormatter(10),
            ],
            focusNode: _phoneNode,
            controller: _phoneEditingController,
            keyboardType: TextInputType.phone,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: buildInputDecoration(
              context: context,
              labelText: 'โทรศัพท์',
              hintText: 'โปรดระบุเบอร์โทรศัพท์',
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            inputFormatters: [
              LengthLimitingTextInputFormatter(50),
            ],
            focusNode: _emailNode,
            controller: _emailEditingController,
            keyboardType: TextInputType.emailAddress,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            decoration: buildInputDecoration(
              context: context,
              labelText: 'อีเมล',
              hintText: 'โปรดระบุอีเมล',
            ),
          ),
        ],
      ),
    );
  }

  void _showRemoveConfirm(BuildContext context, Customer data) {
    showConfirmDialog(context, "ต้องการลบลูกค้าใช่หรือไม่?", () {
      _viewModel.removeCustomerById(data.id);
    });
  }

  CustomerParam _getCustomerParam() {
    return CustomerParam(
      name: _nameEditingController.text,
      address: _addressEditingController.text,
      phone: _phoneEditingController.text,
      email: _emailEditingController.text,
      customerType: _customer?.type ?? "",
    );
  }
}
