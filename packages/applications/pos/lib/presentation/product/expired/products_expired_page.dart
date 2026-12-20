// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:pos/presentation/core/page_bar.dart';
import 'package:design_system/widgets/error_state.dart';
import 'package:intl/intl.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/product_lot.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/constants.dart';
import 'package:pos/presentation/core/readable_option.dart';
import 'package:pos/presentation/product/argument.dart';
import 'package:pos/presentation/product/expired/products_expired_state.dart';
import 'package:pos/presentation/product/expired/products_expired_view_model.dart';
import 'package:design_system/theme/app_colors.dart';
import 'products_expire_ui_model.dart';

class ProductsExpiredPage extends StatefulWidget {
  const ProductsExpiredPage({super.key});

  @override
  State<StatefulWidget> createState() => _ProductsExpiredPageState();
}

class _ProductsExpiredPageState extends State<ProductsExpiredPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  final _format = NumberFormat("#,##0.00", "en_US");

  late ProductsExpiredViewModel _viewModel;

  Range _value = Range.before180Days;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<ProductsExpiredViewModel>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _viewModel.initData();
      _viewModel.selectRange(_value);
    });
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  /// The range dropdown's widest; on a phone it takes what the row leaves.
  static const double _dropdownMaxWidth = 320;

  static String _rangeName(Languages languages, Range range) =>
      switch (range) {
        Range.expired90Day => languages.expiredInLastDays(90),
        Range.expired60Day => languages.expiredInLastDays(60),
        Range.expired30Day => languages.expiredInLastDays(30),
        Range.today => languages.expiresToday,
        Range.before30Days => languages.expiringWithinDays(30),
        Range.before60Days => languages.expiringWithinDays(60),
        Range.before90Days => languages.expiringWithinDays(90),
        Range.before180Days => languages.expiringWithinDays(180),
        Range.before240Days => languages.expiringWithinDays(240),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: buildPageBar(
        context,
        Languages.of(context).productsExpiredTitle,
      ),
      body: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final Size size = MediaQuery.of(context).size;
    return SizedBox(
      height: size.height,
      width: size.width,
      child: Column(
        children: <Widget>[
          _buildMenu(),
          _buildReceiveList(),
          _buildTotalCost(),
        ],
      ),
    );
  }

  Container _buildMenu() {
    return Container(
      padding: const EdgeInsets.only(
          right: defaultPagePadding, left: defaultPagePadding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          // Shrinks on a phone: an English range name is wider than it.
          Flexible(child: _buildDropdown()),
        ],
      ),
    );
  }

  ValueListenableBuilder<ProductsExpiredState> _buildDropdown() {
    return ValueListenableBuilder<ProductsExpiredState>(
      valueListenable: _viewModel.state,
      builder: (BuildContext context, ProductsExpiredState state, _) {
        final data = state.ranges;
        if (data.isNotEmpty) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Container(
                height: 40,
                constraints: const BoxConstraints(maxWidth: _dropdownMaxWidth),
                child: DropdownButton(
                  value: _value,
                  isExpanded: true,
                  alignment: AlignmentDirectional.center,
                  style: TextStyle(
                    fontSize: 14.0,
                    color: AppColors.of(context).textPrimary,
                  ),
                  selectedItemBuilder: (context) => chosenLabels([
                    for (final range in data)
                      _rangeName(Languages.of(context), range),
                  ], overflow: TextOverflow.ellipsis),
                  items: [
                    for (final range in data)
                      readableOption(
                          range, _rangeName(Languages.of(context), range),
                          overflow: TextOverflow.ellipsis),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _value = value!;
                    });
                    _viewModel.selectRange(value as Range);
                  },
                ),
              ),
            ],
          );
        } else {
          return Container(
            height: 50,
          );
        }
      },
    );
  }

  ValueListenableBuilder<ProductsExpiredState> _buildReceiveList() {
    return ValueListenableBuilder<ProductsExpiredState>(
      valueListenable: _viewModel.state,
      builder: (BuildContext context, ProductsExpiredState state, _) {
        if (state.loading && state.items.isEmpty) {
          return Expanded(
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 6,
                color: Theme.of(context).colorScheme.primary,
                strokeCap: StrokeCap.round,
              ),
            ),
          );
        }
        final error = state.error;
        if (error != null) {
          return Expanded(
            child: ErrorState(message: error, onRetry: _viewModel.retry),
          );
        }
        return _buildProductLots(state.items);
      },
    );
  }

  Expanded _buildProductLots(List<ProductLot> items) {
    return Expanded(
      child: ListView.builder(
        itemCount: items.length,
        itemBuilder: (context, index) {
          final data = items[index];
          return ListTile(
            leading: Text("${index + 1}"),
            title: Text(data.getExpireDate() +
                ("  Name: ${data.product?.name ?? "-"}")),
            subtitle: Text(
                "Lot: ${data.lotNumber}  Quantity: ${data.quantity}  Cost: ${_format.format(data.costPrice)}"),
            trailing: Text(_format.format(data.costPrice * data.quantity)),
            onTap: () {
              _nextToProductLotEdit(context, data);
            },
          );
        },
      ),
    );
  }

  Container _buildTotalCost() {
    return Container(
      padding: const EdgeInsets.all(defaultPagePadding),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Text(Languages.of(context).totalCost),
          ValueListenableBuilder<ProductsExpiredState>(
            valueListenable: _viewModel.state,
            builder: (BuildContext context, ProductsExpiredState state, _) {
              return Text(
                '฿${_format.format(state.totalCost)}',
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _nextToProductLotEdit(
      BuildContext context, ProductLot content) async {
    var _ = await Navigator.pushNamed(context, productLotEditRoute,
        arguments: ProductLotArgument(content));
    _viewModel.selectRange(_value);
  }
}
