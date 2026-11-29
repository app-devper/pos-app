import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:design_system/widgets/title_bar.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/product_return/product_return.dart';
import 'package:pos/domain/model/product_return/param.dart';
import 'package:pos/domain/model/sale/money.dart';
import 'package:pos/presentation/core/core_widget.dart';
import 'package:pos/presentation/order/return/product_return_view_model.dart';
import 'package:design_system/theme/spacing.dart';

class ProductReturnWidget extends StatefulWidget {
  final String orderId;
  final String orderItemId;
  final String productName;
  final double price;
  final int maxReturnable;
  final Function() onComplete;

  const ProductReturnWidget({
    super.key,
    required this.orderId,
    required this.orderItemId,
    required this.productName,
    required this.price,
    required this.maxReturnable,
    required this.onComplete,
  });

  @override
  State<StatefulWidget> createState() => _ProductReturnWidgetState();
}

class _ProductReturnWidgetState extends State<ProductReturnWidget> {
  bool _loadingShown = false;

  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _refundController = TextEditingController();
  final _reasonController = TextEditingController();

  late ProductReturnViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<ProductReturn> _created;

  @override
  void initState() {
    _viewModel = sl<ProductReturnViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _created = _viewModel.created.listen(_onCreated);
    _quantityController.text = widget.maxReturnable.toString();
    _refundController.text =
        roundMoney(widget.price * widget.maxReturnable).toStringAsFixed(2);
    _quantityController.addListener(_onQuantityChanged);
    super.initState();
  }

  void _onQuantityChanged() {
    final quantity = int.tryParse(_quantityController.text) ?? 0;
    _refundController.text =
        roundMoney(widget.price * quantity).toStringAsFixed(2);
  }

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onCreated(ProductReturn created) {
    Navigator.of(context).pop();
    widget.onComplete();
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
    _created.cancel();
    _quantityController.removeListener(_onQuantityChanged);
    _quantityController.dispose();
    _refundController.dispose();
    _reasonController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TitleBar(
          title: "รับคืนสินค้า",
          onBack: () {
            Navigator.of(context).pop();
          },
          action: 'ยืนยัน',
          onAction: _submit,
        ),
        const Divider(height: 1),
        // Scrolls on a screen too short for the form (a phone held sideways).
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.productName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'คืนได้สูงสุด ${widget.maxReturnable}',
                    style:
                        TextStyle(color: AppColors.of(context).textSecondary),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(6),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    controller: _quantityController,
                    keyboardType: TextInputType.number,
                    decoration: buildInputDecoration(
                      context: context,
                      labelText: 'จำนวนที่คืน',
                      hintText: 'โปรดระบุจำนวนที่คืน',
                    ),
                    validator: (value) {
                      final quantity = int.tryParse(value ?? '') ?? 0;
                      if (quantity <= 0) {
                        return 'โปรดระบุจำนวนที่คืน';
                      }
                      if (quantity > widget.maxReturnable) {
                        return 'คืนได้สูงสุด ${widget.maxReturnable}';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(10),
                      ...moneyInputFormatters,
                    ],
                    controller: _refundController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: buildInputDecoration(
                      context: context,
                      labelText: 'จำนวนเงินคืน',
                      hintText: 'โปรดระบุจำนวนเงินคืน',
                    ),
                    validator: (value) {
                      if (value == null ||
                          value.isEmpty ||
                          double.tryParse(value) == null ||
                          !double.parse(value).isFinite) {
                        return 'โปรดระบุจำนวนเงินคืน';
                      }
                      if (double.tryParse(value)! < 0) {
                        return 'จำนวนเงินคืนต้องมากกว่าหรือเท่ากับ 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(100),
                    ],
                    controller: _reasonController,
                    decoration: buildInputDecoration(
                      context: context,
                      labelText: 'เหตุผลการคืน',
                      hintText: 'โปรดระบุเหตุผลการคืน (ถ้ามี)',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _viewModel.createProductReturn(
      CreateProductReturnParam(
        orderId: widget.orderId,
        reason: _reasonController.text.trim(),
        items: [
          ProductReturnItemParam(
            orderItemId: widget.orderItemId,
            quantity: int.tryParse(_quantityController.text) ?? 0,
            refund: double.tryParse(_refundController.text) ?? 0,
          ),
        ],
      ),
    );
  }
}
