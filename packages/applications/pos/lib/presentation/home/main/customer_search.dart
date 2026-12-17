// Flutter imports:
import 'package:design_system/theme/radius.dart';
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/widgets/error_state.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/presentation/home/main/customer_search_view_model.dart';

class CustomerSearch extends StatefulWidget {
  final Function(Function) onRefresh;
  final Function(Customer) onSelected;

  const CustomerSearch({
    super.key,
    required this.onSelected,
    required this.onRefresh,
  });

  @override
  State<StatefulWidget> createState() {
    return _CustomerSearchState();
  }
}

class _CustomerSearchState extends State<CustomerSearch> {
  final _customerEditingController = TextEditingController();
  final _customerNode = FocusNode();

  late CustomerSearchViewModel _viewModel;

  @override
  void initState() {
    _viewModel = sl<CustomerSearchViewModel>();
    _viewModel.getCacheCustomers();
    widget.onRefresh(() {
      _viewModel.getCacheCustomers();
    });
    super.initState();
  }

  @override
  void dispose() {
    _customerNode.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _customerNode.requestFocus();
    return _buildCustomers();
  }

  Column _buildCustomers() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          child: TextField(
            focusNode: _customerNode,
            controller: _customerEditingController,
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.all(0),
              hintText: 'ค้นหา...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
                borderSide: BorderSide.none,
              ),
              fillColor: AppColors.of(context).border,
              filled: true,
            ),
            onChanged: (value) {
              _viewModel.searchCustomer(value);
            },
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: ValueListenableBuilder<String?>(
            valueListenable: _viewModel.error,
            builder: (context, error, customers) => error == null
                ? customers!
                : ErrorState(
                    message: error,
                    onRetry: _viewModel.getCacheCustomers,
                  ),
            child: _buildList(),
          ),
        )
      ],
    );
  }

  Widget _buildList() {
    return ValueListenableBuilder<List<Customer>?>(
      valueListenable: _viewModel.items,
      builder: (context, items, _) {
        if (items == null) {
          return Center(
            child: CircularProgressIndicator(
              strokeWidth: 6,
              color: Theme.of(context).colorScheme.primary,
              strokeCap: StrokeCap.round,
            ),
          );
        }
        return ListView.builder(
          shrinkWrap: true,
          itemBuilder: (context, i) => ListTile(
            title: Text(items[i].name),
            subtitle: Text(items[i].code),
            onTap: () {
              widget.onSelected(items[i]);
            },
          ),
          itemCount: items.length,
        );
      },
    );
  }
}
