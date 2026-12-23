import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:design_system/widgets/decimal_input.dart';
import 'package:design_system/widgets/dialogs.dart';
import 'package:design_system/widgets/title_bar.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/param.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/presentation/product/core/catalogue_edit.dart';
import 'package:pos/domain/repositories/product_repository.dart';

/// The stock tab's ปรับจำนวนคงเหลือ dialog for [stock].
void showStockQuantityDialog(
  BuildContext context, {
  required ProductStock stock,
  required Function(ProductStock) onComplete,
}) {
  showCenterDialog(
    minWidth: 320,
    minHeight: 430,
    maxHeight: inputNumberDialogMaxHeight,
    maxWidth: 320,
    context: context,
    builder: (context) =>
        ProductStockQuantityWidget(stock: stock, onComplete: onComplete),
  );
}

class ProductStockQuantityWidget extends StatefulWidget {
  final ProductStock stock;
  final Function(ProductStock) onComplete;

  const ProductStockQuantityWidget({
    super.key,
    required this.onComplete,
    required this.stock,
  });

  @override
  State<StatefulWidget> createState() => _ProductStockQuantityWidgetState();
}

class _ProductStockQuantityWidgetState
    extends State<ProductStockQuantityWidget> {
  String number = "";

  late CatalogueEdit<ProductStock> _viewModel;

  final _productRepo = sl<ProductRepository>();
  late StreamSubscription<String> _errors;
  late StreamSubscription<ProductStock> _updated;

  bool _loadingShown = false;

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onUpdated(ProductStock data) {
    Navigator.pop(context);
    widget.onComplete(data);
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
  void initState() {
    _viewModel = CatalogueEdit<ProductStock>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _updated = _viewModel.completed.listen(_onUpdated);
    super.initState();
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _updated.cancel();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TitleBar(
          title: "ปรับจำนวนคงเหลือ",
          onBack: () {
            Navigator.pop(context);
          },
          action: "ยืนยัน",
          onAction: () {
            _updateProductStockQuantity();
          },
        ),
        const Divider(height: 1),
        Flexible(
          child: DecimalInput(
            isShowDot: false,
            // As many digits as a lot can be received with (the lot form).
            maxLength: 4,
            title: "จำนวนคงเหลือ",
            onChange: (value) {
              number = value;
            },
            onDone: (value) {
              number = value;
              _updateProductStockQuantity();
            },
          ),
        )
      ],
    );
  }

  /// Nothing typed sends nothing: it used to set the lot to 0.
  void _updateProductStockQuantity() {
    final quantity = int.tryParse(number);
    if (quantity == null) return;
    _viewModel.run(() => _productRepo.updateProductStockQuantityById(
          widget.stock.id,
          UpdateProductStockQuantityParam(quantity: quantity),
        ));
  }
}
