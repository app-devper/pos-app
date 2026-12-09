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
import 'category_edit_view_model.dart';

class CategoryEditPage extends StatefulWidget {
  final Category category;

  const CategoryEditPage({super.key, required this.category});

  @override
  State<StatefulWidget> createState() => _CategoryEditPageState();
}

class _CategoryEditPageState extends State<CategoryEditPage> {
  final _formKey = GlobalKey<FormState>();

  late final _nameEditingController =
      TextEditingController(text: widget.category.name);
  late final _valueEditingController =
      TextEditingController(text: widget.category.value);
  late final _descriptionEditingController =
      TextEditingController(text: widget.category.description);

  late CustomSnackBar _snackBar;

  late CategoryEditViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Category> _updated;
  late StreamSubscription<Category> _removed;

  bool _loadingShown = false;
  late bool _requireCustomerOrder = widget.category.requireCustomerOrder;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CategoryEditViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _updated = _viewModel.updated.listen(_onUpdated);
    _removed = _viewModel.removed.listen(_onRemoved);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.getCategoryById(widget.category.id);
    });
  }

  void _showError(String message) {
    _snackBar.hideAll();
    _snackBar.showErrorSnackBar(message);
  }

  void _onUpdated(Category category) {
    _snackBar.hideAll();
    _snackBar.showSnackBar(
        text: Languages.of(context).savedNamed(category.name));
  }

  void _onRemoved(Category category) {
    Navigator.pop(context, category);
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
    _valueEditingController.dispose();
    _descriptionEditingController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _snackBar = CustomSnackBar(key: const Key("snackbar"), context: context);
    return Scaffold(
      body: AppFormPage(
        title: Languages.of(context).categoryEditTitle,
        actionLabel: 'ยืนยัน',
        onAction: () => _viewModel.updateCategoryById(
            widget.category.id, _getCategoryParam()),
        onBack: () => Navigator.maybePop(context),
        formKey: _formKey,
        danger: _buildDelete(context),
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

  Widget _buildDelete(BuildContext context) {
    return TextButton(
      onPressed: () => _showRemoveCategoryConfirm(context, widget.category),
      style: TextButton.styleFrom(
        foregroundColor: CustomColor.error,
        minimumSize: const Size.fromHeight(48),
      ),
      child: Text(
        Languages.of(context).deleteCategory,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  void _showRemoveCategoryConfirm(BuildContext context, Category category) {
    showConfirmDialog(context, "ต้องการลบประเภทสินค้าใช่หรือไม่?", () {
      _viewModel.removeCategoryById(category.id);
    });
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
