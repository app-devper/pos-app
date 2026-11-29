import 'package:design_system/theme/radius.dart';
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
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/customer/param.dart';
import 'package:pos/presentation/core/core_widget.dart';
import 'package:pos/presentation/customer/add/customer_add_view_model.dart';

class CustomerAddPage extends StatefulWidget {
  final Function() onBack;
  final Function() onAdd;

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

  final _nameEditingController = TextEditingController();
  final _addressEditingController = TextEditingController();
  final _phoneEditingController = TextEditingController();
  final _emailEditingController = TextEditingController();

  final _nameNode = FocusNode();
  final _addressNode = FocusNode();
  final _phoneNode = FocusNode();
  final _emailNode = FocusNode();

  late CustomerAddViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Customer> _created;

  ItemType? _customer = customerTypes.first;
  final List<ItemType> _customers = customerTypes;

  bool _loadingShown = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CustomerAddViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _created = _viewModel.created.listen(_onCreated);
  }

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onCreated(Customer customer) {
    widget.onAdd();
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
          title: "เพิ่มลูกค้า",
          onBack: () {
            widget.onBack();
          },
          action: "ยืนยัน",
          onAction: () {
            if (_formKey.currentState!.validate()) {
              _viewModel.createCustomer(_getCustomerParam());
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

  Widget _buildBody() {
    return SingleChildScrollView(
      child: PageContainer(
        maxWidth: 640,
        padding: const EdgeInsets.all(8),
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
