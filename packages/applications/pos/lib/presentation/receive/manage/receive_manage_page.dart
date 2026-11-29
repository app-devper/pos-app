import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/widget_ext.dart';
import 'package:common/core/error/failure.dart';
import 'package:pos/presentation/core/page_bar.dart';
import 'package:design_system/theme/color.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/app_card.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/widgets/buttons.dart';
import 'package:design_system/widgets/page_container.dart';
import 'package:design_system/widgets/snack_bar.dart';
import 'package:intl/intl.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/receive/param.dart';
import 'package:pos/domain/model/receive/receive.dart';
import 'package:pos/domain/model/receive/receive_item.dart';
import 'package:pos/domain/model/supplier/supplier.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/constants.dart';
import 'package:pos/domain/repositories/product_repository.dart';
import 'receive_item_dialog.dart';
import 'receive_manage_state.dart';
import 'receive_manage_view_model.dart';
import 'receive_supplier_picker.dart';
import 'package:pos/presentation/receive/manage/receive_line_tile.dart';

class ReceiveManagePage extends StatefulWidget {
  final String? receiveId;

  const ReceiveManagePage({super.key, required this.receiveId});

  @override
  State<StatefulWidget> createState() => _ReceiveManagePageState();
}

class _ReceiveManagePageState extends State<ReceiveManagePage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _format = NumberFormat("#,##0.00", "en_US");

  final _formKey = GlobalKey<FormState>();

  final _referenceEditingController = TextEditingController();

  final _referenceNode = FocusNode();

  late CustomSnackBar _snackBar;
  late ReceiveManageViewModel _viewModel;

  final _subscriptions = <StreamSubscription<void>>[];

  /// The only thing on this screen the view model does not own: which supplier
  /// the user has picked. Everything else is read from state.
  String? _supplierId;

  bool _loadingShown = false;

  ReceiveManageState get _state => _viewModel.state.value;

  Receive? get _receive => _state.receive;

  List<Supplier> get _suppliers => _state.receiveSuppliers;

  List<ReceiveItem> get _receiveItems => _state.items;

  double get _totalCost => _state.totalCost;

  Supplier? get _supplier =>
      _suppliers.where((item) => item.id == _supplierId).firstOrNull;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<ReceiveManageViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _subscriptions.addAll([
      _viewModel.loaded.listen(_onReceiveLoaded),
      _viewModel.created.listen(_onCreated),
      _viewModel.updated.listen(_onUpdated),
      _viewModel.removed.listen(_onRemoved),
      _viewModel.errors.listen(_showError),
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewModel.getReceiveById(widget.receiveId);
    });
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
    setState(() {});
  }

  /// Seeds the form from an existing document. The picker and the list read
  /// state directly, so this only has to set what the user can then edit.
  void _onReceiveLoaded(Receive receive) {
    setState(() {
      _supplierId = receive.supplierId;
    });
    _referenceEditingController.text = receive.reference;
  }

  void _onCreated(Receive receive) {
    _snackBar.hideAll();
    _snackBar.showSnackBar(text: Languages.of(context).added);
  }

  void _onUpdated(Receive receive) {
    _snackBar.hideAll();
    _snackBar.showSnackBar(
        text: receive.isImported
            ? Languages.of(context).stockImported
            : Languages.of(context).saved);
  }

  void _onRemoved(Receive receive) {
    Navigator.pop(context, receive);
  }

  void _showError(String message) {
    _snackBar.hideAll();
    _snackBar.showErrorSnackBar(message);
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    _viewModel.state.removeListener(_onStateChanged);
    _referenceEditingController.dispose();
    _referenceNode.dispose();

    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _snackBar = CustomSnackBar(key: const Key("snackbar"), context: context);

    return Scaffold(
      key: _scaffoldKey,
      appBar: buildPageBar(context, Languages.of(context).receiveManageTitle),
      body: _buildBody(context),
    );
  }

  bool get _isDraft => _receive != null && !_receive!.isImported;

  Widget _buildBody(BuildContext context) {
    final sections = <Widget>[
      if (_receive != null && !_state.itemsReady)
        TextButton(
            onPressed: () => _viewModel.getReceiveItemsById(_receive!.id),
            child: const Text('โหลดรายการอีกครั้ง')),
      AbsorbPointer(
          absorbing: _receive?.isImported == true, child: _buildInfoSection()),
      if (_receive == null)
        _buildAddButton()
      else if (_receive!.isImported)
        const Text('นำเข้าสต็อกแล้ว',
            key: Key('receive-imported'), textAlign: TextAlign.center)
      else
        _buildAddProductButton(),
      if (_receive != null) _buildLinesSection(),
      if (_isDraft) _buildDraftActions(),
      if (_isDraft) _buildDelete(),
    ];
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: PageContainer(
          maxWidth: appFormMaxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < sections.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.lg),
                sections[i],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoSection() {
    return AppFormSection(
      title: 'ข้อมูลใบรับสินค้า',
      children: [
        _buildSuppliers(),
        TextFormField(
          controller: _referenceEditingController,
          focusNode: _referenceNode,
          textInputAction: TextInputAction.done,
          decoration: appFieldDecoration(context, label: 'หมายเลขอ้างอิง'),
        ),
      ],
    );
  }

  Widget _buildSuppliers() {
    return ReceiveSupplierPicker(
      suppliers: _suppliers,
      value: _supplier,
      onChanged: (Supplier? value) {
        setState(() {
          _supplierId = value?.id;
        });
      },
      onAdd: () {
        _nextToSupplierAdd(context);
      },
      addLabel: Languages.of(context).addSupplier,
    );
  }

  Widget _buildLinesSection() {
    final lines = [
      for (var index = 0; index < _receiveItems.length; index++) ...[
        if (index > 0) const Divider(height: 1),
        ReceiveLineTile(
          line: _receiveItems[index],
          imported: _receive?.isImported == true,
          onDelete: () {
            if (!_receive!.isImported) {
              _showRemoveItemAlertDialog(context, index);
            }
          },
        ),
      ],
    ];
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'รายการสินค้า',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (lines.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text('ยังไม่มีรายการสินค้า', textAlign: TextAlign.center),
            )
          else
            ...lines,
          const Divider(height: AppSpacing.lg),
          _buildTotalCost(),
        ],
      ),
    );
  }

  Widget _buildTotalCost() {
    return Row(
      children: <Widget>[
        Text(Languages.of(context).totalCost),
        Expanded(
          child: Text(
            '฿ ${_format.format(_totalCost)}',
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }

  Widget _buildAddButton() {
    return ButtonWidget(
      key: const Key("add"),
      onClicked: () => submitForm(_formKey, () {
        if (_receive == null) {
          _viewModel.createReceive(_getReceiveParam());
        }
      }),
      text: "สร้างใบรับสินค้า",
    );
  }

  Widget _buildAddProductButton() {
    return OutlinedButton.icon(
      key: const Key("product"),
      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
      onPressed: _addReceiveItem,
      icon: const Icon(Icons.add),
      label: const Text("เพิ่มรายการสินค้า"),
    );
  }

  /// Save, and import into stock: the second asks before it changes stock.
  Widget _buildDraftActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          key: const Key("update"),
          style:
              OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          onPressed: () => submitForm(_formKey, () {
            _viewModel.updateReceiveById(
                _receive!.id, _getUpdateReceiveParam());
          }),
          child: const Text("บันทึก"),
        ),
        if (_receiveItems.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          FilledButton(
            key: const Key('import-receive'),
            style:
                FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: () => submitForm(
              _formKey,
              () => showConfirmDialog(context, 'ยืนยันนำใบรับสินค้าเข้าสต็อก?',
                  () async {
                final saved = await _viewModel.updateReceiveById(
                    _receive!.id, _getUpdateReceiveParam());
                if (saved) await _viewModel.importReceive(_receive!.id);
              }),
            ),
            child: const Text('นำเข้าสต็อก'),
          ),
        ],
      ],
    );
  }

  Widget _buildDelete() {
    return TextButton(
      key: const Key('delete-receive'),
      onPressed: () => _showRemoveAlertDialog(context),
      style: TextButton.styleFrom(
        foregroundColor: CustomColor.error,
        minimumSize: const Size.fromHeight(48),
      ),
      child: Text(
        Languages.of(context).deleteReceive,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  ReceiveParam _getReceiveParam() {
    return ReceiveParam(
      supplierId: _supplier?.id ?? "",
      reference: _referenceEditingController.text.trim(),
    );
  }

  UpdateReceiveParam _getUpdateReceiveParam({List<ReceiveItem>? items}) {
    return UpdateReceiveParam(
      supplierId: _supplier?.id ?? "",
      reference: _referenceEditingController.text.trim(),
      totalCost: _totalCost,
      items: items ?? _receiveItems,
    );
  }

  void _showRemoveAlertDialog(BuildContext context) {
    showConfirmDialog(context, "ต้องการลบใบรับสินค้าใช่หรือไม่", () {
      if (_receive != null) {
        _viewModel.removeReceiveById(_receive!.id);
      }
    });
  }

  void _showRemoveItemAlertDialog(BuildContext context, int index) {
    showConfirmDialog(context, "ต้องการลบสินค้าใช่หรือไม่", () {
      final items = List<ReceiveItem>.of(_receiveItems)..removeAt(index);
      _viewModel.updateReceiveById(
          _receive!.id, _getUpdateReceiveParam(items: items));
    });
  }

  Future<void> _addReceiveItem() async {
    if (_state.loading || !_state.itemsReady) {
      return;
    }
    try {
      final products = await sl<ProductRepository>().getProducts();
      if (!mounted) return;
      final item = await ReceiveItemDialog.show(context,
          receiveId: _receive!.id, products: products);
      if (!mounted || item == null) return;
      await _viewModel.updateReceiveById(_receive!.id,
          _getUpdateReceiveParam(items: [..._receiveItems, item]));
    } on Exception catch (e) {
      if (mounted) _snackBar.showErrorSnackBar(toFailure(e).getMessage());
    }
  }

  Future<void> _nextToSupplierAdd(BuildContext context) async {
    var _ = await Navigator.pushNamed(context, supplierAddRoute);
    _viewModel.getSuppliers();
  }
}
