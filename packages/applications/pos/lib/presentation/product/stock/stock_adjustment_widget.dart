// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/form/form_validators.dart';
import 'package:design_system/design_system.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/domain/model/stock_adjustment/param.dart';
import 'package:pos/domain/model/stock_adjustment/stock_adjustment.dart';
import 'package:pos/domain/repositories/stock_adjustment_repository.dart';
import 'package:pos/presentation/product/core/catalogue_edit.dart';
import 'package:pos/presentation/product/stock/stock_direction_toggle.dart';

const _deltaMaxLength = 6;
const _noteMaxLength = 100;
const _dialogWidth = 360.0;
const _dialogHeight = 560.0;

class StockAdjustmentWidget extends StatefulWidget {
  final ProductStock stock;
  final Function() onComplete;

  const StockAdjustmentWidget({
    super.key,
    required this.stock,
    required this.onComplete,
  });

  /// Opens the form as a dialog. A tap on the barrier does not close it: the
  /// text typed would be lost.
  static void show(
    BuildContext context, {
    required ProductStock stock,
    required Function() onComplete,
  }) {
    showCenterDialog(
      context: context,
      minWidth: _dialogWidth,
      minHeight: _dialogHeight,
      maxWidth: _dialogWidth,
      maxHeight: _dialogHeight,
      barrierDismissible: false,
      builder: (_) => StockAdjustmentWidget(
        stock: stock,
        onComplete: onComplete,
      ),
    );
  }

  @override
  State<StatefulWidget> createState() => _StockAdjustmentWidgetState();
}

class _StockAdjustmentWidgetState extends State<StockAdjustmentWidget> {
  bool _loadingShown = false;

  final _formKey = GlobalKey<FormState>();
  final _deltaKey = GlobalKey<FormFieldState<String>>();
  final _deltaController = TextEditingController();
  final _noteController = TextEditingController();

  String? _reason;
  bool _isIncrease = true;

  late CatalogueEdit<StockAdjustment> _viewModel;

  final _adjustments = sl<StockAdjustmentRepository>();
  late StreamSubscription<String> _errors;
  late StreamSubscription<StockAdjustment> _created;

  void _showError(String message) {
    showAlertDialog(context, message, () {});
  }

  void _onCreated(StockAdjustment created) {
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
  void initState() {
    _viewModel = CatalogueEdit<StockAdjustment>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _created = _viewModel.completed.listen(_onCreated);
    super.initState();
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _created.cancel();
    _deltaController.dispose();
    _noteController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppFormDialogBody(
      title: 'ปรับสต็อกสินค้า',
      actionLabel: 'ยืนยัน',
      onAction: _save,
      onBack: () => Navigator.of(context).pop(),
      formKey: _formKey,
      children: [
        Text(
          'ล็อต ${widget.stock.lotNumber} คงเหลือ ${widget.stock.quantity}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        DropdownInput<String>(
          hintText: 'เหตุผลการปรับสต็อก',
          options: stockAdjustmentReasons,
          value: _reason,
          getLabel: (value) => value,
          validator: (value) =>
              value == null ? 'โปรดระบุเหตุผลการปรับสต็อก' : null,
          onChanged: (value) => setState(() => _reason = value),
        ),
        StockDirectionToggle(
          isIncrease: _isIncrease,
          onChanged: _onDirectionChanged,
        ),
        TextFormField(
          key: _deltaKey,
          inputFormatters: [
            LengthLimitingTextInputFormatter(_deltaMaxLength),
            ...wholeNumberFormatters,
          ],
          controller: _deltaController,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          decoration: appFieldDecoration(
            context,
            label: 'จำนวน',
            hint: 'โปรดระบุจำนวนที่ต้องการปรับ',
          ),
          validator: _validateDelta,
        ),
        TextFormField(
          inputFormatters: [LengthLimitingTextInputFormatter(_noteMaxLength)],
          controller: _noteController,
          textInputAction: TextInputAction.done,
          decoration: appFieldDecoration(
            context,
            label: 'หมายเหตุ',
            hint: 'โปรดระบุหมายเหตุ (ถ้ามี)',
          ),
        ),
      ],
    );
  }

  void _onDirectionChanged(bool increase) {
    setState(() => _isIncrease = increase);
    // The limit only applies to a decrease: re-check a quantity already typed.
    if (_deltaController.text.isNotEmpty) _deltaKey.currentState?.validate();
  }

  String? _validateDelta(String? value) {
    final invalid = FormValidators.wholeNumber(value, label: 'จำนวน', min: 1);
    if (invalid != null) return invalid;
    final onHand = widget.stock.quantity;
    if (!_isIncrease && int.parse(value!.trim()) > onHand) {
      return 'ลดได้ไม่เกิน $onHand';
    }
    return null;
  }

  void _save() {
    final magnitude = int.parse(_deltaController.text.trim());
    final delta = _isIncrease ? magnitude : -magnitude;
    final reason = _reason!;
    _viewModel.run(() => _adjustments.createStockAdjustment(
          CreateStockAdjustmentParam(
            productId: widget.stock.productId,
            stockId: widget.stock.id,
            reason: reason,
            note: _noteController.text.trim(),
            delta: delta,
          ),
        ));
  }
}
