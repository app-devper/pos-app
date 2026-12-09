import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/widgets/snack_bar.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product_lot.dart';
import 'package:pos/localizations/language/languages.dart';
import 'product_lot_edit_view_model.dart';

const _quantityLabel = 'จำนวน';

class ProductLotEditPage extends StatefulWidget {
  final ProductLot productLot;

  const ProductLotEditPage({super.key, required this.productLot});

  @override
  State<StatefulWidget> createState() => _ProductLotEditPageState();
}

class _ProductLotEditPageState extends State<ProductLotEditPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameEditingController = TextEditingController();
  final _quantityEditingController = TextEditingController();
  final _lotNumberEditingController = TextEditingController();
  final _expireDateEditingController = TextEditingController();
  final _costPriceEditingController = TextEditingController();

  final _quantityNode = FocusNode();

  late CustomSnackBar _snackBar;
  late ProductLotEditViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<ProductLot> _loaded;
  late StreamSubscription<ProductLot> _updated;

  bool _loadingShown = false;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<ProductLotEditViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _loaded = _viewModel.loaded.listen(_onLoaded);
    _updated = _viewModel.updated.listen(_onUpdated);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewModel.getProductLot(widget.productLot);
    });
  }

  void _showError(String message) {
    _snackBar.hideAll();
    _snackBar.showErrorSnackBar(message);
  }

  void _onLoaded(ProductLot data) {
    _nameEditingController.text = data.product?.name ?? "-";
    _costPriceEditingController.text = data.costPrice.toString();
    _quantityEditingController.text = data.quantity.toString();
    _lotNumberEditingController.text = data.lotNumber;
    _expireDateEditingController.text = data.getExpireDate();
    FocusScope.of(context).requestFocus(_quantityNode);
  }

  void _onUpdated(ProductLot data) {
    _snackBar.hideAll();
    _snackBar.showSnackBar(text: Languages.of(context).saved);
  }

  void _onStateChanged() {
    final state = _viewModel.state.value;
    if (state.loading && !_loadingShown) {
      _loadingShown = true;
      _snackBar.hideAll();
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
    _loaded.cancel();
    _updated.cancel();
    for (final controller in [
      _nameEditingController,
      _quantityEditingController,
      _lotNumberEditingController,
      _expireDateEditingController,
      _costPriceEditingController,
    ]) {
      controller.dispose();
    }
    _quantityNode.dispose();

    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _snackBar = CustomSnackBar(key: const Key("snackbar"), context: context);
    return Scaffold(
      body: AppFormPage(
        title: Languages.of(context).productLotEditTitle,
        actionLabel: Languages.of(context).saveButton,
        onAction: _save,
        onBack: () => Navigator.maybePop(context),
        formKey: _formKey,
        children: [
          AppFormSection(
            title: 'ข้อมูลล็อต',
            subtitle: 'แก้ไขได้เฉพาะจำนวน',
            children: [
              _readOnlyField(_nameEditingController, 'ชื่อสินค้า'),
              _readOnlyField(_lotNumberEditingController, 'เลขล็อต'),
              _readOnlyField(_costPriceEditingController, 'ราคาทุน'),
              _readOnlyField(_expireDateEditingController, 'วันหมดอายุ'),
            ],
          ),
          AppFormSection(
            title: 'จำนวนคงเหลือ',
            children: [
              TextFormField(
                controller: _quantityEditingController,
                focusNode: _quantityNode,
                inputFormatters: wholeNumberFormatters,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                decoration:
                    appFieldDecoration(context, label: '$_quantityLabel*'),
                validator: (value) =>
                    FormValidators.wholeNumber(value, label: _quantityLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _readOnlyField(TextEditingController controller, String label) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      decoration: appFieldDecoration(context, label: label),
    );
  }

  void _save() {
    _viewModel.updateProductLot(
      widget.productLot.id,
      UpdateProductLotQuantityParam(
        quantity: int.parse(_quantityEditingController.text.trim()),
      ),
    );
  }
}
