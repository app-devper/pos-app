import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:pos/presentation/core/page_bar.dart';
import 'package:design_system/widgets/snack_bar.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/order/order_summary.dart';
import 'package:pos/domain/model/order/param.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/constants.dart';
import 'package:pos/presentation/order/bill_summary.dart';
import 'package:pos/presentation/order/argument.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/widgets/filter_pills.dart';
import 'package:design_system/widgets/responsive.dart';
import 'package:design_system/theme/color.dart';
import 'order_list_tile.dart';
import 'order_state.dart';
import 'order_ui_model.dart';
import 'order_view_model.dart';

class OrderPage extends StatefulWidget {
  const OrderPage({super.key});

  @override
  State<StatefulWidget> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final _scaffoldKey = GlobalKey<ScaffoldState>();

  /// The filter's keys, as the view model takes them; the chips name them
  /// in the page's language ([_choiceName]).
  static const _choices = ['All', 'Store', 'Online'];
  int _defaultChoiceIndex = 0;

  final _viewNode = FocusNode();

  late CustomSnackBar _snackBar;
  late OrderViewModel _viewModel;
  late StreamSubscription<String> _errors;
  late StreamSubscription<OrderRangeSelection> _rangeSelections;

  late DateTime _startDate = DateTime.now();

  late DateTime _endDate;

  bool _isAdmin = false;

  Range _value = Range.today;
  double _totalCost = 0;
  double _total = 0;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<OrderViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _errors = _viewModel.errors.listen(_showError);
    _rangeSelections = _viewModel.rangeSelections.listen(_onRangeSelected);
    // These used to run one after another through the listener: checkLogin
    // set a flag the page read to call initData, which set another flag to
    // call selectRange. Nothing in the chain depended on the step before it.
    _viewModel.checkLogin();
    _viewModel.initData();
    _viewModel.selectRange(_value);
  }

  void _onStateChanged() {
    final state = _viewModel.state.value;
    setState(() {
      _totalCost = state.totalCost;
      _total = state.total;
      _isAdmin = state.isAdmin;
    });
  }

  void _showError(String message) {
    _snackBar.hideAll();
    _snackBar.showErrorSnackBar(message);
  }

  void _onRangeSelected(OrderRangeSelection selection) {
    if (selection.range == Range.dateRange) {
      _selectRangeDate(selection.startDate, selection.range);
    } else if (selection.range == Range.date) {
      _selectDate(_startDate, selection.range);
    } else {
      setState(() {
        _startDate = selection.startDate;
        _endDate = selection.endDate;
        _value = selection.range;
      });
      _viewModel.getOrderItem(
          _choices[_defaultChoiceIndex], _getOrderRangeParam());
    }
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _errors.cancel();
    _rangeSelections.cancel();
    _viewModel.dispose();
    _viewNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The list sits inside the shell's Scaffold, which would float this
    // page's bars over its foot. Its own messenger shows them on this
    // page's Scaffold instead, whose bottom bar, the foot, they rise above.
    return ScaffoldMessenger(
      child: Builder(builder: (pageContext) {
        _snackBar =
            CustomSnackBar(key: const Key("snackbar"), context: pageContext);
        return GestureDetector(
          onTap: () => FocusScope.of(context).requestFocus(_viewNode),
          child: Scaffold(
            key: _scaffoldKey,
            appBar: buildPageBar(
              context,
              Languages.of(context).ordersTitle,
            ),
            body: AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: CustomColor.statusBarColor,
              ),
              child: _buildBody(context),
            ),
            bottomNavigationBar: BillSummary(
                total: _total, totalCost: _totalCost, showCost: _isAdmin),
          ),
        );
      }),
    );
  }

  Widget _buildBody(BuildContext context) {
    return Column(
      children: <Widget>[
        _buildMenu(context),
        _buildOrderList(),
      ],
    );
  }

  ValueListenableBuilder<OrderState> _buildDropdown(BuildContext context) {
    return ValueListenableBuilder<OrderState>(
      valueListenable: _viewModel.state,
      builder: (BuildContext context, OrderState state, _) {
        final data = state.ranges;
        if (data.isNotEmpty && _isAdmin) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              SizedBox(
                height: 40,
                child: DropdownButton(
                  value: _value,
                  alignment: AlignmentDirectional.center,
                  style: TextStyle(
                    fontSize: 14.0,
                    color: AppColors.of(context).textPrimary,
                  ),
                  items: data.map((Range range) {
                    return DropdownMenuItem<Range>(
                      value: range,
                      child: Text(
                        _rangeName(Languages.of(context), range),
                        style: TextStyle(
                          fontSize: 14.0,
                          color: AppColors.of(context).textPrimary,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    _viewModel.selectRange(value as Range);
                  },
                ),
              ),
              _buildDate(),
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

  Widget _buildMenu(BuildContext context) {
    if (_isAdmin && Responsive.isMobile(context)) {
      // A phone: the pills on a row of their own, the range under them at
      // the end, so the two never crowd each other.
      return Container(
        padding: const EdgeInsets.only(
            right: defaultPagePadding, left: defaultPagePadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildFilter(),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _buildDropdown(context),
            ),
          ],
        ),
      );
    }
    if (_isAdmin) {
      return Container(
        padding: const EdgeInsets.only(
            right: defaultPagePadding, left: defaultPagePadding),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            // Flexible: on a phone the chips wrap under each other instead
            // of pushing the date range off the screen.
            Flexible(child: _buildFilter()),
            _buildDropdown(context),
          ],
        ),
      );
    } else {
      return Container();
    }
  }

  Row _buildDate() {
    if (_value == Range.today ||
        _value == Range.yesterday ||
        _value == Range.date) {
      return Row(
        children: <Widget>[
          Text(
            Languages.of(context).shortDate(_startDate),
            style: TextStyle(
                fontSize: 14.0, color: AppColors.of(context).textPrimary),
          ),
        ],
      );
    } else if (_value == Range.currentMonth ||
        _value == Range.month ||
        _value == Range.lastMonth) {
      return Row(
        children: <Widget>[
          Text(
            Languages.of(context).shortMonth(_startDate),
            style: TextStyle(
                fontSize: 14.0, color: AppColors.of(context).textPrimary),
          ),
        ],
      );
    } else {
      return Row(
        children: <Widget>[
          Text(
            Languages.of(context).shortDate(_startDate),
            style: TextStyle(
                fontSize: 14.0, color: AppColors.of(context).textPrimary),
          ),
          Text(
            " - ",
            style: TextStyle(
                fontSize: 14.0, color: AppColors.of(context).textPrimary),
          ),
          Text(
            Languages.of(context)
                .shortDate(_endDate.subtract(const Duration(days: 1))),
            style: TextStyle(
                fontSize: 14.0, color: AppColors.of(context).textPrimary),
          ),
        ],
      );
    }
  }

  /// The channel a bill was sold through: all, the shop, online.
  Widget _buildFilter() {
    return FilterPills<String>(
      selected: _choices[_defaultChoiceIndex],
      items: [
        for (final (index, choice) in _choices.indexed)
          FilterPill<String>(
            value: choice,
            label: _choiceName(Languages.of(context), index),
          ),
      ],
      onSelected: (choice) {
        setState(() => _defaultChoiceIndex = _choices.indexOf(choice));
        _viewModel.getOrderItem(choice, _getOrderRangeParam());
      },
    );
  }

  static String _choiceName(Languages languages, int index) =>
      switch (_choices[index]) {
        'Store' => languages.billFilterStore,
        'Online' => languages.billFilterOnline,
        _ => languages.billFilterAll,
      };

  static String _rangeName(Languages languages, Range range) => switch (range) {
        Range.today => languages.rangeToday,
        Range.yesterday => languages.rangeYesterday,
        Range.date => languages.rangeDate,
        Range.dateRange => languages.rangeDateRange,
        Range.currentMonth => languages.rangeCurrentMonth,
        Range.lastMonth => languages.rangeLastMonth,
        // Not offered by the view model; named for completeness.
        Range.last7Days || Range.last30Days || Range.month => range.name,
      };

  ValueListenableBuilder<OrderState> _buildOrderList() {
    return ValueListenableBuilder<OrderState>(
      valueListenable: _viewModel.state,
      builder: (BuildContext context, OrderState state, _) {
        final orders = state.orders;
        if (orders != null) {
          return Expanded(
            child: Column(
              children: [
                OrderListHeading(showCost: _isAdmin),
                Expanded(
                  child: ListView.separated(
                    itemCount: orders.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = orders[index];
                      return OrderListTile(
                        index: index,
                        order: item,
                        showCost: _isAdmin,
                        onTap: () {
                          _nextToOrderDetail(context, item);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        } else {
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
      },
    );
  }

  Future<void> _selectRangeDate(DateTime currentDate, Range range) async {
    final DateTimeRange? result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2021, 1, 1),
      lastDate: currentDate,
      currentDate: currentDate,
      saveText: Languages.of(context).dateRangeDone,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );

    if (result != null) {
      setState(() {
        _startDate = result.start;
        _endDate = result.end.add(const Duration(days: 1));
        _value = range;
      });
      _viewModel.getOrderItem(
          _choices[_defaultChoiceIndex], _getOrderRangeParam());
    }
  }

  Future<void> _selectDate(DateTime currentDate, Range range) async {
    final DateTime? result = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: DateTime(2021, 1, 1),
      lastDate: DateTime.now(),
      currentDate: currentDate,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
    );
    if (result != null) {
      setState(() {
        _startDate = result;
        _endDate = result.add(const Duration(days: 1));
        _value = range;
      });
      _viewModel.getOrderItem(
          _choices[_defaultChoiceIndex], _getOrderRangeParam());
    }
  }

  GetOrderRangeParam _getOrderRangeParam() {
    return GetOrderRangeParam(
      startDate: _startDate.toUtc().toIso8601String(),
      endDate: _endDate.toUtc().toIso8601String(),
    );
  }

  Future<void> _nextToOrderDetail(
      BuildContext context, OrderSummary content) async {
    var _ = await Navigator.pushNamed(context, orderDetailRoute,
        arguments: OrderArgument(content.id));
    _viewModel.getOrderItem(
        _choices[_defaultChoiceIndex], _getOrderRangeParam());
  }
}
