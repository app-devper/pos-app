import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/category/category.dart';
import 'package:pos/domain/model/category/param.dart';
import 'package:pos/localizations/language/languages.dart';
import 'category_add_view_model.dart';

class CategoryAddPage extends StatefulWidget {
  const CategoryAddPage({super.key});

  @override
  State<StatefulWidget> createState() => _CategoryAddPageState();
}

class _CategoryAddPageState extends State<CategoryAddPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameEditingController = TextEditingController();
  final _valueEditingController = TextEditingController();
  final _descriptionEditingController = TextEditingController();

  final _nameNode = FocusNode();

  late CustomSnackBar _snackBar;

  late CategoryAddViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Category> _created;

  bool _loadingShown = false;
  bool _requireCustomerOrder = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CategoryAddViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _created = _viewModel.created.listen(_onCreated);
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

  void _showError(String message) {
    _snackBar.hideAll();
    _snackBar.showErrorSnackBar(message);
  }

  /// The form stays open for the next category, emptied and with no errors.
  void _onCreated(Category category) {
    _snackBar.hideAll();
    _snackBar.showSnackBar(
        text: Languages.of(context).addedNamed(category.name));
    _formKey.currentState?.reset();
    _nameEditingController.clear();
    _valueEditingController.clear();
    _descriptionEditingController.clear();
    FocusScope.of(context).requestFocus(_nameNode);
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _created.cancel();
    _nameEditingController.dispose();
    _valueEditingController.dispose();
    _descriptionEditingController.dispose();
    _nameNode.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _snackBar = CustomSnackBar(key: const Key("snackbar"), context: context);
    return Scaffold(
      body: AppFormPage(
        title: Languages.of(context).categoryAddTitle,
        actionLabel: 'ยืนยัน',
        onAction: () => _viewModel.createCategory(_getCategoryParam()),
        onBack: () => Navigator.maybePop(context),
        formKey: _formKey,
        children: _sections(context),
      ),
    );
  }

  List<Widget> _sections(BuildContext context) {
    return [
      AppFormSection(
        title: 'ข้อมูลประเภทสินค้า',
        subtitle: 'โปรดระบุชื่อและรหัสของประเภทสินค้า',
        children: [
          TextFormField(
            focusNode: _nameNode,
            controller: _nameEditingController,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            decoration: appFieldDecoration(context, label: 'ชื่อประเภท*'),
            validator: (value) => FormValidators.required(value, 'ชื่อประเภท'),
          ),
          TextFormField(
            controller: _valueEditingController,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.next,
            decoration: appFieldDecoration(context, label: 'รหัส*'),
            validator: (value) => FormValidators.required(value, 'รหัส'),
          ),
          TextFormField(
            controller: _descriptionEditingController,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            decoration: appFieldDecoration(context, label: 'คำอธิบาย'),
          ),
        ],
      ),
      AppFormSection(
        title: 'การขาย',
        children: [
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(Languages.of(context).requireCustomerOrder),
            value: _requireCustomerOrder,
            onChanged: (newValue) =>
                setState(() => _requireCustomerOrder = newValue ?? false),
            controlAffinity: ListTileControlAffinity.leading,
          ),
        ],
      ),
    ];
  }

  CategoryParam _getCategoryParam() {
    return CategoryParam(
      name: _nameEditingController.text.trim(),
      value: _valueEditingController.text.trim(),
      description: _descriptionEditingController.text.trim(),
      requireCustomerOrder: _requireCustomerOrder,
    );
  }
}
