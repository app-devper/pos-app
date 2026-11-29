// Flutter imports:
import 'package:design_system/theme/radius.dart';
import 'package:flutter/material.dart';
import 'package:design_system/theme/app_colors.dart';

// Package imports:
import 'package:design_system/widgets/title_bar.dart';

// Project imports:
import 'package:pos/presentation/core/readable_tab.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/customer/customer.dart';

// Project imports:

class CustomerDetailWidget extends StatefulWidget {
  final Customer customer;
  final Function() onBack;
  final Function() onEdit;
  final Function() onClickEdit;

  const CustomerDetailWidget({
    super.key,
    required this.onBack,
    required this.customer,
    required this.onEdit,
    required this.onClickEdit,
  });

  @override
  State<StatefulWidget> createState() => _CustomerDetailWidgetState();
}

class _CustomerDetailWidgetState extends State<CustomerDetailWidget>
    with TickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    _tabController = TabController(length: 2, vsync: this);
    super.initState();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TitleBar(
          title: widget.customer.name,
          onBack: () {
            widget.onBack();
          },
          action: "แก้ไข",
          onAction: () {
            widget.onClickEdit();
          },
        ),
        const Divider(height: 1),
        Expanded(
          child: buildTabBar(),
        )
      ],
    );
  }

  Widget buildTabBar() {
    return Column(
      children: <Widget>[
        Stack(
          fit: StackFit.passthrough,
          alignment: Alignment.bottomCenter,
          children: <Widget>[
            const Divider(height: 1),
            TabBar.secondary(
              indicator: UnderlineTabIndicator(
                borderSide: BorderSide(
                    color: Theme.of(context).colorScheme.primary, width: 2.0),
              ),
              isScrollable: false,
              labelColor: AppColors.of(context).textPrimary,
              controller: _tabController,
              tabs: const <Widget>[
                ReadableTab('ข้อมูลทั่วไป'),
                ReadableTab('ประวัติการซื้อ'),
              ],
            ),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: <Widget>[
              Container(
                  margin: const EdgeInsets.all(8.0),
                  child: Column(
                    children: [
                      _buildCustomerInfo(widget.customer),
                    ],
                  )),
              Container(
                margin: const EdgeInsets.all(8.0),
                child: const Center(child: Text('ประวัติการซื้อ tab')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerInfo(Customer customer) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Column(
        children: [
          _buildListItem('ประเภทลูกค้า', findCustomerType(customer.type).name),
          _buildListItem('หมายเลขลูกค้า', customer.code),
          _buildListItem('ชื่อลูกค้า', customer.name),
          _buildListItem('ที่อยู่', customer.address),
          _buildListItem('โทรศัพท์', customer.phone),
          _buildListItem('อีเมล', customer.email),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildListItem(String title, String subtitle) {
    return Column(
      children: [
        ListTile(
          title: Text(
            title,
            style: TextStyle(
              color: AppColors.of(context).textPrimary,
              fontSize: 16.0,
            ),
          ),
          trailing: Text(
            subtitle,
            style: TextStyle(
              color: AppColors.of(context).textPrimary,
              fontSize: 16.0,
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Divider(height: 1),
        )
      ],
    );
  }
}
