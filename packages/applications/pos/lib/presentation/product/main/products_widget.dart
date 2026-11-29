// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/widgets/app_tag.dart';
import 'package:design_system/widgets/filter_pills.dart';
import 'package:design_system/widgets/responsive.dart';
import 'package:design_system/widgets/search_decoration.dart';

// Project imports:
import 'package:pos/presentation/core/list_empty_state.dart';
import 'package:pos/presentation/core/more_commands_button.dart';
import 'package:pos/container.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/widgets/error_state.dart';
import 'product_list_row.dart';
import 'products_state.dart';
import 'products_view_model.dart';
import 'package:pos/localizations/language/languages.dart';

class ProductsWidget extends StatefulWidget {
  final Function(Product) onSelected;
  final Function() onMenu;

  /// Adds the first one, offered while the list is empty.
  final VoidCallback onAdd;

  const ProductsWidget({
    super.key,
    required this.onSelected,
    required this.onMenu,
    required this.onAdd,
  });

  @override
  State<StatefulWidget> createState() => _ProductsWidgetState();
}

class _ProductsWidgetState extends State<ProductsWidget> {
  final _searchEditingController = TextEditingController();
  final _searchNumberNode = FocusNode();
  final _viewNode = FocusNode();

  bool _sortBalance = false;

  late ProductsViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<ProductsViewModel>();
    _viewModel.searchProduct('', _sortBalance);
  }

  @override
  void dispose() {
    _searchNumberNode.dispose();
    _viewNode.dispose();

    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _buildBody();
  }

  Column _buildBody() {
    final isMobile = Responsive.isMobile(context);
    return Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(8),
                child: ValueListenableBuilder<TextEditingValue>(
                  // A clear button once there is text, as selling's has.
                  valueListenable: _searchEditingController,
                  builder: (context, value, _) => TextField(
                    focusNode: _searchNumberNode,
                    controller: _searchEditingController,
                    // The selling screen's search field, with a clear button;
                    // its side padding is the prefix icon's, as the list's
                    // pane can be 250 px.
                    decoration: buildSearchDecoration(
                      context,
                      hintText: 'ค้นหาสิ่งที่คุณต้องการ...',
                      suffixIcon: value.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: Languages.of(context).clearSearch,
                              splashRadius: 20,
                              onPressed: () {
                                FocusScope.of(context).requestFocus(_viewNode);
                                _searchEditingController.text = "";
                                _viewModel.searchProduct("", _sortBalance);
                              },
                              icon: const Icon(Icons.clear),
                            ),
                    ).copyWith(
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12)),
                    onChanged: (value) {
                      _viewModel.searchProduct(value, _sortBalance);
                    },
                    onSubmitted: (value) {},
                  ),
                ),
              ),
            ),
            // The list's main action, in sight on every screen size.
            IconButton.filled(
              tooltip: Languages.of(context).productAddTitle,
              onPressed: widget.onAdd,
              icon: const Icon(Icons.add),
              style: IconButton.styleFrom(
                backgroundColor: AppColors.of(context).primaryFill,
                foregroundColor: AppColors.of(context).onPrimaryFill,
              ),
            ),
            const SizedBox(width: 8),
            if (isMobile) ...[
              MoreCommandsButton(onPressed: () => widget.onMenu()),
              const SizedBox(width: 8),
            ]
          ],
        ),
        // The pills, and the sort at their end: off the search's row,
        // which a 320 px pane cannot spare.
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
          child: Row(
            children: [
              Expanded(child: _buildStockPills()),
              // Names the order shown; the tooltip says what a tap does.
              Tooltip(
                message: _sortBalance
                    ? Languages.of(context).sortByName
                    : Languages.of(context).sortByBalance,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _sortBalance = !_sortBalance;
                      _viewModel.searchProduct(
                          _searchEditingController.text, _sortBalance);
                    });
                  },
                  icon: const Icon(Icons.sort, size: 20),
                  label: Text(_sortBalance
                      ? Languages.of(context).sortedByBalanceShort
                      : Languages.of(context).sortedByNameShort),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        _buildProductList(),
      ],
    );
  }

  /// ทั้งหมด, ใกล้หมด and หมด, each with how many the search found.
  Widget _buildStockPills() {
    return ValueListenableBuilder<ProductsState>(
      valueListenable: _viewModel.state,
      builder: (context, state, _) {
        final strings = Languages.of(context);
        return Align(
          alignment: AlignmentDirectional.centerStart,
          // Wrapped, not scrolled: a narrow pane hid the last pill.
          child: FilterPills<ProductStockFilter>(
            selected: state.stockFilter,
            onSelected: _viewModel.selectStockFilter,
            items: [
              FilterPill(
                value: ProductStockFilter.all,
                label: strings.allCategories,
                count: state.counts.all,
              ),
              FilterPill(
                value: ProductStockFilter.low,
                label: strings.lowStock,
                count: state.counts.low,
                tone: AppTagTone.warning,
              ),
              FilterPill(
                value: ProductStockFilter.out,
                label: strings.outOfStock,
                count: state.counts.out,
              ),
            ],
          ),
        );
      },
    );
  }

  void _retry() =>
      _viewModel.searchProduct(_searchEditingController.text, _sortBalance);

  ValueListenableBuilder<ProductsState> _buildProductList() {
    return ValueListenableBuilder<ProductsState>(
      valueListenable: _viewModel.state,
      builder: (BuildContext context, ProductsState state, _) {
        // A failed load used to fall through to an empty list, which reads as
        // "there is nothing" rather than "we could not find out".
        if (state.error != null && state.items.isEmpty) {
          return Expanded(
            child: ErrorState(
              message: state.error!,
              onRetry: _retry,
            ),
          );
        }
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
        if (state.items.isEmpty) {
          return Expanded(
            child: ListEmptyState(
              // A search, or a stock pill, that finds nothing is not a shop
              // without products.
              searched: _searchEditingController.text.isNotEmpty ||
                  state.stockFilter != ProductStockFilter.all,
              icon: Icons.inventory_2_outlined,
              title: Languages.of(context).noProductsYet,
              addLabel: Languages.of(context).addFirstProduct,
              onAdd: widget.onAdd,
            ),
          );
        }
        return _buildProducts(state.items);
      },
    );
  }

  Expanded _buildProducts(List<Product> item) {
    return Expanded(
      child: ListView.builder(
        itemCount: item.length,
        itemBuilder: (context, index) {
          final content = item[index];
          return Column(children: [
            ProductListRow(
              product: content,
              onTap: () => widget.onSelected(content),
            ),
            const Divider(height: 1),
          ]);
        },
      ),
    );
  }
}
