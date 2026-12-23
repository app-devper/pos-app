// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/widgets/empty_state.dart';
import 'package:design_system/widgets/error_state.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/order/order_summary.dart';
import 'package:pos/presentation/constants.dart';
import 'package:pos/presentation/customer/main/customer_orders_view_model.dart';
import 'package:pos/presentation/order/argument.dart';
import 'package:pos/presentation/order/main/order_list_tile.dart';

/// The ประวัติการซื้อ tab: the customer's bills, newest first, each opening
/// the bill. Cancelled bills stay listed, marked, as in the bills list.
class CustomerOrdersWidget extends StatefulWidget {
  final String customerCode;

  const CustomerOrdersWidget({super.key, required this.customerCode});

  @override
  State<CustomerOrdersWidget> createState() => _CustomerOrdersWidgetState();
}

class _CustomerOrdersWidgetState extends State<CustomerOrdersWidget> {
  late final CustomerOrdersViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<CustomerOrdersViewModel>();
    _load();
  }

  @override
  void didUpdateWidget(CustomerOrdersWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customerCode != widget.customerCode) _load();
  }

  void _load() => _viewModel.load(widget.customerCode);

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: _viewModel.error,
      builder: (context, error, list) => error == null
          ? list!
          : ErrorState(message: error, onRetry: _load),
      child: ValueListenableBuilder<List<OrderSummary>?>(
        valueListenable: _viewModel.orders,
        builder: (context, orders, _) => switch (orders) {
          null => const Center(child: CircularProgressIndicator()),
          [] => const EmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'ยังไม่มีประวัติการซื้อ',
            ),
          _ => _buildList(orders),
        },
      ),
    );
  }

  Widget _buildList(List<OrderSummary> orders) {
    return ListView.separated(
      itemCount: orders.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) => OrderListTile(
        index: index,
        order: orders[index],
        showCost: false,
        onTap: () => _open(orders[index]),
      ),
    );
  }

  Future<void> _open(OrderSummary order) async {
    await Navigator.pushNamed(context, orderDetailRoute,
        arguments: OrderArgument(order.id));
    // A bill may have been cancelled or changed while it was open.
    if (mounted) _load();
  }
}
