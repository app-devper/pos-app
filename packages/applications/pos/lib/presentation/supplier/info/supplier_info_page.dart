import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/app_form.dart';
import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:pos/presentation/core/page_bar.dart';
import 'package:design_system/widgets/buttons.dart';
import 'package:design_system/widgets/snack_bar.dart';

import 'package:design_system/widgets/page_container.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/domain/model/supplier/param.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/supplier/info/supplier_info_state.dart';
import 'package:pos/presentation/supplier/info/supplier_info_view_model.dart';

const double _saveButtonHeight = 50;

class SupplierInfoPage extends StatefulWidget {
  const SupplierInfoPage({super.key});

  @override
  State<StatefulWidget> createState() => _SupplierInfoPageState();
}

class _SupplierInfoPageState extends State<SupplierInfoPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  final _nameEditingController = TextEditingController();
  final _addressEditingController = TextEditingController();
  final _phoneEditingController = TextEditingController();
  final _taxIdEditingController = TextEditingController();

  final _viewNode = FocusNode();
  final _nameNode = FocusNode();
  final _addressNode = FocusNode();
  final _phoneNode = FocusNode();
  final _taxIdNode = FocusNode();

  late CustomSnackBar _snackBar;
  late SupplierInfoViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<Supplier> _updated;

  bool _loadingShown = false;
  bool _infoLoaded = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<SupplierInfoViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _updated = _viewModel.updated.listen(_onUpdated);
    _viewModel.getSupplierInfo();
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

  void _onStateChanged() {
    final state = _viewModel.state.value;
    if (state.supplier != null && !_infoLoaded) {
      _infoLoaded = true;
      _nameEditingController.text = state.supplier!.name;
      _addressEditingController.text = state.supplier!.address;
      _phoneEditingController.text = state.supplier!.phone;
      _taxIdEditingController.text = state.supplier!.taxId;
    }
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
    _updated.cancel();
    _viewNode.dispose();
    _nameNode.dispose();
    _addressNode.dispose();
    _phoneNode.dispose();
    _taxIdNode.dispose();

    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _snackBar = CustomSnackBar(key: const Key("snackbar"), context: context);
    return Scaffold(
      key: _scaffoldKey,
      appBar: buildPageBar(
        context,
        Languages.of(context).supplierInfoTitle,
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return SingleChildScrollView(
      child: PageContainer(
        maxWidth: appFormMaxWidth,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          children: <Widget>[
            _buildHint(),
            _buildForm(context),
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.md),
            ),
            _buildAddButton(),
          ],
        ),
      ),
    );
  }

  /// Says why the form is empty when the shop has no profile yet.
  Widget _buildHint() {
    return ValueListenableBuilder<SupplierInfoState>(
      valueListenable: _viewModel.state,
      builder: (context, state, _) {
        final hint = state.hint;
        if (hint == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.md),
          child: Text(hint, textAlign: TextAlign.center),
        );
      },
    );
  }

  Column _buildForm(BuildContext context) {
    return Column(
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.md),
        ),
        buildTextFormField(
          context,
          _nameNode,
          _nameEditingController,
          "ชื่อร้าน*",
          TextInputType.text,
          _addressNode,
        ),
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.md),
        ),
        buildAddressFormField(
          context,
          _addressNode,
          _addressEditingController,
          "ที่อยู่*",
          TextInputType.text,
          _phoneNode,
        ),
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.md),
        ),
        buildTextFormField(
          context,
          _phoneNode,
          _phoneEditingController,
          "เบอร์โทร",
          TextInputType.phone,
          _taxIdNode,
        ),
        const Padding(
          padding: EdgeInsets.only(top: AppSpacing.md),
        ),
        buildTextFormField(
          context,
          _taxIdNode,
          _taxIdEditingController,
          "เลขประจำตัวผู้เสียภาษี",
          TextInputType.text,
          _viewNode,
        ),
      ],
    );
  }

  SizedBox _buildAddButton() {
    return SizedBox(
      width: double.infinity,
      height: _saveButtonHeight,
      child: ButtonWidget(
        key: const Key("update"),
        onClicked: () {
          _viewModel.updateSupplierInfo(_getSupplierParam());
        },
        text: Languages.of(context).saveButton,
      ),
    );
  }

  SupplierParam _getSupplierParam() {
    return SupplierParam(
      name: _nameEditingController.text,
      address: _addressEditingController.text,
      phone: _phoneEditingController.text,
      taxId: _taxIdEditingController.text,
    );
  }
}
