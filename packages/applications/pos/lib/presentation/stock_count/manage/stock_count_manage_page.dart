import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/color.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:common/core/form/form_validators.dart';

// Package imports:
import 'package:pos/presentation/core/page_bar.dart';
import 'package:design_system/widgets/snack_bar.dart';

// Project imports:
import 'package:pos/presentation/core/lot_name.dart';
import 'package:pos/presentation/core/readable_tile.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/stock_count/param.dart';
import 'package:pos/domain/model/stock_count/stock_count.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:design_system/widgets/dialogs.dart';
import 'package:pos/presentation/stock_count/manage/stock_count_detail_line.dart';
import 'package:pos/presentation/stock_count/manage/stock_count_item_picker_widget.dart';
import 'package:pos/presentation/stock_count/manage/stock_count_manage_state.dart';
import 'package:pos/presentation/stock_count/manage/stock_count_manage_view_model.dart';

class StockCountManagePage extends StatefulWidget {
  final String? stockCountId;

  const StockCountManagePage({super.key, this.stockCountId});

  @override
  State<StatefulWidget> createState() => _StockCountManagePageState();
}

class _StockCountManagePageState extends State<StockCountManagePage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _formKey = GlobalKey<FormState>();
  final _noteController = TextEditingController();

  late CustomSnackBar _snackBar;
  late StockCountManageViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<StockCount> _created;

  bool get _isViewOnly => widget.stockCountId != null;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<StockCountManageViewModel>();
    _errors = _viewModel.errors.listen(_showError);
    _created = _viewModel.created.listen(_onCreated);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewModel.getStockCountById(widget.stockCountId);
    });
  }

  void _showError(String message) {
    _snackBar.hideAll();
    _snackBar.showErrorSnackBar(message);
  }

  void _onCreated(StockCount created) {
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _errors.cancel();
    _created.cancel();
    _noteController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _snackBar = CustomSnackBar(key: const Key("snackbar"), context: context);
    if (_isViewOnly) {
      return Scaffold(
        key: _scaffoldKey,
        appBar: buildPageBar(
          context,
          Languages.of(context).stockCountManageTitle,
        ),
        body: ValueListenableBuilder<StockCountManageState>(
          valueListenable: _viewModel.state,
          builder: (context, state, _) =>
              _buildDetail(state.stockCount, state.productNames),
        ),
      );
    }
    return Scaffold(
      key: _scaffoldKey,
      body: ValueListenableBuilder<StockCountManageState>(
        valueListenable: _viewModel.state,
        builder: (context, state, _) => _buildCreateForm(state),
      ),
    );
  }

  Widget _buildDetail(
      StockCount? stockCount, Map<String, String> productNames) {
    if (stockCount == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          stockCount.countNo,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          stockCount.getCreatedDate(),
          style: TextStyle(color: AppColors.of(context).textSecondary),
        ),
        if (stockCount.note.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(stockCount.note),
        ],
        const SizedBox(height: AppSpacing.md),
        Divider(height: 1),
        ...stockCount.items.map(
          (item) => Column(
            children: [
              StockCountDetailLine(
                  item: item, productName: productNames[item.productId]),
              const Divider(height: 1),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCreateForm(StockCountManageState state) {
    return AppFormPage(
      title: Languages.of(context).stockCountCreateTitle,
      actionLabel: 'บันทึก',
      onAction: _submit,
      onBack: () => Navigator.maybePop(context),
      formKey: _formKey,
      children: [
        AppFormSection(
          title: 'ข้อมูลการนับ',
          children: [
            TextFormField(
              controller: _noteController,
              textInputAction: TextInputAction.done,
              decoration: appFieldDecoration(
                context,
                label: 'หมายเหตุ',
                hint: 'โปรดระบุหมายเหตุ (ถ้ามี)',
              ),
            ),
          ],
        ),
        AppFormSection(
          title: 'สินค้าที่นับ',
          children: [
            if (state.items.isEmpty)
              Text(
                'ยังไม่มีสินค้าที่นับ',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.of(context).textSecondary),
              )
            else
              Column(
                children: [
                  for (var index = 0; index < state.items.length; index++) ...[
                    if (index > 0) const Divider(height: AppSpacing.lg),
                    _buildCountRow(index, state.items[index]),
                  ],
                ],
              ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48)),
              onPressed: _addItem,
              icon: const Icon(Icons.add),
              label: const Text('เพิ่มสินค้า'),
            ),
          ],
        ),
      ],
    );
  }

  /// One counted lot: what it is, and the number counted, which must be a
  /// whole number from 0; a bad one is told at its own field.
  Widget _buildCountRow(int index, StockCountItemParam item) {
    final lot = 'ล็อต ${item.lotNumber}, ในระบบ ${item.systemQuantity}';
    final removeLabel = Languages.of(context).removeCountLine(
        '${item.productName} ${lotName(Languages.of(context), item.lotNumber, row: index + 1)}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReadableTile(
          label: '${item.productName}\n$lot',
          title: Text(item.productName),
          subtitle: Text(lot),
          contentPadding: EdgeInsets.zero,
          trailing: IconButton(
            tooltip: removeLabel,
            splashRadius: 20,
            icon: const Icon(Icons.delete, color: CustomColor.error),
            onPressed: () => _viewModel.removeItem(index),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          key: ValueKey(item.stockId),
          initialValue: item.counted < 0 ? '' : item.counted.toString(),
          inputFormatters: wholeNumberFormatters,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          decoration: appFieldDecoration(context, label: 'นับได้'),
          validator: (value) =>
              FormValidators.wholeNumber(value, label: 'จำนวนที่นับ'),
          onChanged: (value) =>
              _viewModel.updateCounted(index, int.tryParse(value.trim()) ?? -1),
        ),
      ],
    );
  }

  void _addItem() {
    showCenterDialog(
      context: context,
      builder: (context) => StockCountItemPickerWidget(
        onSelected: (item) {
          _viewModel.addItem(item);
        },
      ),
    );
  }

  void _submit() {
    if (_viewModel.state.value.items.isEmpty) {
      _snackBar.hideAll();
      _snackBar.showErrorSnackBar('โปรดเพิ่มสินค้าอย่างน้อย 1 รายการ');
      return;
    }
    _viewModel.createStockCount(_noteController.text.trim());
  }
}
