// Flutter imports:
import 'package:design_system/theme/radius.dart';
import 'package:design_system/theme/color.dart';
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/number_ext.dart';
import 'package:common/core/ext/widget_ext.dart';
import 'package:design_system/widgets/title_bar.dart';

// Project imports:
import 'package:pos/presentation/core/readable_tab.dart';
import 'package:pos/domain/model/core/core.dart';
import 'package:pos/domain/model/product/product.dart';
import 'package:design_system/widgets/dialogs.dart';
import 'package:pos/presentation/product/history/product_history_widget.dart';
import 'package:pos/presentation/product/main/product_stock_card.dart';
import 'package:pos/presentation/product/price/product_price_widget.dart';
import 'package:pos/presentation/product/stock/product_stock_quantity_widget.dart';
import 'package:pos/presentation/product/stock/product_stock_sequence_widget.dart';
import 'package:pos/presentation/product/stock/product_stock_widget.dart';
import 'package:pos/presentation/product/stock/stock_adjustment_history_widget.dart';
import 'package:pos/presentation/product/stock/stock_adjustment_widget.dart';
import 'package:pos/presentation/product/unit/product_unit_widget.dart';
import 'package:design_system/theme/app_colors.dart';

class ProductDetailWidget extends StatefulWidget {
  final Product product;
  final Function() onBack;
  final Function() onEdit;
  final Function() onClickEdit;
  final Function(String productId)? onClearSoldFirst;

  const ProductDetailWidget({
    super.key,
    required this.onBack,
    required this.product,
    required this.onEdit,
    required this.onClickEdit,
    this.onClearSoldFirst,
  });

  @override
  State<StatefulWidget> createState() => _ProductDetailWidgetState();
}

class _ProductDetailWidgetState extends State<ProductDetailWidget>
    with TickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    _tabController = TabController(length: 6, vsync: this);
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
          title: widget.product.name,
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
                ReadableTab('หน่วยนับ'),
                ReadableTab('ราคา'),
                ReadableTab('สต็อก'),
                ReadableTab('ประวัติ'),
                ReadableTab('ปรับสต็อก'),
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
                child: _buildProductInfo(widget.product),
              ),
              Container(
                margin: const EdgeInsets.all(8.0),
                child: _buildUnits(widget.product),
              ),
              Container(
                margin: const EdgeInsets.all(8.0),
                child: _buildPrices(widget.product),
              ),
              Container(
                margin: const EdgeInsets.all(8.0),
                child: _buildStocks(widget.product),
              ),
              Container(
                margin: const EdgeInsets.all(8.0),
                child: ProductHistoryWidget(
                  productId: widget.product.id,
                ),
              ),
              Container(
                margin: const EdgeInsets.all(8.0),
                child: StockAdjustmentHistoryWidget(
                  productId: widget.product.id,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductInfo(Product product) {
    Color colorStatus = CustomColor.success;
    if (product.status == productStatusInactive) {
      colorStatus = CustomColor.error;
    }
    final drugInfo = product.drugInfo;
    return SingleChildScrollView(
      child: Column(
        children: [
          Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Column(
              children: [
                _buildListItem(
                    'ประเภทสินค้า', findCategoryType(product.category).name),
                _buildListItem('ชื่อสินค้า', product.name),
                if (product.nameEn != null && product.nameEn!.isNotEmpty)
                  _buildListItem('ชื่อสินค้า (EN)', product.nameEn!),
                _buildListItem('บาร์โค้ด/รหัส',
                    product.serialNumber.isEmpty ? '-' : product.serialNumber),
                _buildListItem('การแสดงข้อมูลสินค้า',
                    findProductStatus(product.status).name,
                    color: colorStatus),
                _buildListItem('สต็อกขั้นต่ำ', '${product.minStock}'),
                // pos-api counts a unit sold with no stock down (-1 each) and a
                // cancel of one back up: the units sold first are -soldFirst.
                // Above 0 (a bill cancelled after its sold first was cleared)
                // there is nothing sold first to show.
                if (product.soldFirst < 0) ...[
                  _buildListItem(
                      'ขายก่อน (Sold First)', '${-product.soldFirst}'),
                  if (widget.onClearSoldFirst != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => showConfirmDialog(
                              context,
                              'ยืนยันการล้างค่าขายก่อน '
                              '${-product.soldFirst} ของ ${product.name}',
                              () => widget.onClearSoldFirst?.call(product.id)),
                          child: const Text(
                            'ล้างค่าขายก่อน',
                            style: TextStyle(
                              color: CustomColor.error,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
                if (product.description != null &&
                    product.description!.isNotEmpty)
                  _buildListItem('คำอธิบาย', product.description!),
                const SizedBox(height: 8),
              ],
            ),
          ),
          if (product.drugRegistrations.isNotEmpty)
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text(
                      'ทะเบียนยา',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...product.drugRegistrations.map(
                    (reg) => _buildListItem('', reg),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          if (drugInfo != null)
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Text(
                      'ข้อมูลยา',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (drugInfo.genericName != null &&
                      drugInfo.genericName!.isNotEmpty)
                    _buildListItem('ชื่อสามัญ', drugInfo.genericName!),
                  if (drugInfo.drugType != null &&
                      drugInfo.drugType!.isNotEmpty)
                    _buildListItem('ประเภทยา', drugInfo.drugType!),
                  if (drugInfo.dosageForm != null &&
                      drugInfo.dosageForm!.isNotEmpty)
                    _buildListItem('รูปแบบยา', drugInfo.dosageForm!),
                  if (drugInfo.strength != null &&
                      drugInfo.strength!.isNotEmpty)
                    _buildListItem('ความแรง', drugInfo.strength!),
                  if (drugInfo.indication != null &&
                      drugInfo.indication!.isNotEmpty)
                    _buildListItem('ข้อบ่งใช้', drugInfo.indication!),
                  if (drugInfo.dosage != null && drugInfo.dosage!.isNotEmpty)
                    _buildListItem('ขนาดยา', drugInfo.dosage!),
                  if (drugInfo.sideEffects != null &&
                      drugInfo.sideEffects!.isNotEmpty)
                    _buildListItem('ผลข้างเคียง', drugInfo.sideEffects!),
                  if (drugInfo.contraindications != null &&
                      drugInfo.contraindications!.isNotEmpty)
                    _buildListItem('ข้อห้ามใช้', drugInfo.contraindications!),
                  if (drugInfo.storageCondition != null &&
                      drugInfo.storageCondition!.isNotEmpty)
                    _buildListItem(
                        'เงื่อนไขการเก็บรักษา', drugInfo.storageCondition!),
                  if (drugInfo.manufacturer != null &&
                      drugInfo.manufacturer!.isNotEmpty)
                    _buildListItem('ผู้ผลิต', drugInfo.manufacturer!),
                  if (drugInfo.registrationNo != null &&
                      drugInfo.registrationNo!.isNotEmpty)
                    _buildListItem('เลขทะเบียน', drugInfo.registrationNo!),
                  if (drugInfo.isControlled != null)
                    _buildListItem(
                        'ยาควบคุม', drugInfo.isControlled! ? 'ใช่' : 'ไม่ใช่'),
                  const SizedBox(height: 8),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildListItem(
    String title,
    String subtitle, {
    Color? color,
  }) {
    final textColor = color ?? AppColors.of(context).textPrimary;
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
              color: textColor,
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

  Widget _buildUnits(Product product) {
    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.all(0),
      // The first row adds a unit: until 2026-12-23 nothing in the app did.
      itemCount: product.units.length + 1,
      itemBuilder: (context, row) {
        if (row == 0) return _addUnitRow(context, product);
        final unit = product.units[row - 1];
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      unit.unit,
                      style: const TextStyle(
                        fontSize: 24.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    InkWell(
                      onTap: () {
                        _showEditUnitDialog(context,
                            product: product, unit: unit);
                      },
                      child: Text(
                        'แก้ไข',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontSize: 24.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer()
                  ],
                ),
                const SizedBox(height: 4.0),
                Text(
                  'บาร์โค้ด: ${unit.barcode}',
                  style: TextStyle(
                    fontSize: 16.0,
                    color: AppColors.of(context).textPrimary,
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'ขนาดบรรจุ',
                          style: TextStyle(
                            fontSize: 14.0,
                            color: AppColors.of(context).textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          '${unit.size}',
                          style: const TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'ต้นทุน',
                          style: TextStyle(
                            fontSize: 14.0,
                            color: AppColors.of(context).textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          '฿${formatDouble(unit.costPrice)}',
                          style: const TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'ปริมาณ',
                          style: TextStyle(
                            fontSize: 14.0,
                            color: AppColors.of(context).textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        Text(
                          '${unit.volume > 0 ? unit.volume : "-"}${unit.volumeUnit}',
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPrices(Product product) {
    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.all(0),
      itemCount: product.units.length,
      itemBuilder: (context, index) {
        final unit = product.units[index];
        final prices = product.getProductPricesUnit(unit.id);
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text(
                    unit.unit,
                    style: const TextStyle(
                      fontSize: 24.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      _showAddPriceDialog(context, unit: unit, prices: prices);
                    },
                    child: Text(
                      'เพิ่มราคาขาย',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                        fontSize: 16.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 4.0),
                Text(
                  'ต้นทุนของสินค้า: ฿${formatDouble(unit.costPrice)}',
                  style: TextStyle(
                    fontSize: 16.0,
                    color: AppColors.of(context).textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'ผูกกับประเภทลูกค้า',
                          style: TextStyle(
                            fontSize: 14.0,
                            color: AppColors.of(context).textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        ...prices.map(
                          (e) => Row(
                            children: [
                              Text(
                                e.getCustomerTypeDisplay(),
                                style: const TextStyle(
                                  fontSize: 16.0,
                                ),
                              ),
                              const SizedBox(width: 4.0),
                              InkWell(
                                onTap: () {
                                  _showEditPriceDialog(
                                    context,
                                    unit: unit,
                                    price: e,
                                    prices: prices,
                                  );
                                },
                                child: Text(
                                  'แก้ไข',
                                  style: TextStyle(
                                    fontSize: 14.0,
                                    color:
                                        Theme.of(context).colorScheme.primary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'ราคา',
                          style: TextStyle(
                            fontSize: 14.0,
                            color: AppColors.of(context).textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        ...prices.map(
                          (e) => Text(
                            '฿${formatDouble(e.price)}',
                            style: const TextStyle(
                              fontSize: 16.0,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildStocks(Product product) {
    return ListView.builder(
      shrinkWrap: true,
      padding: const EdgeInsets.all(0),
      itemCount: product.units.length,
      itemBuilder: (context, index) {
        final unit = product.units[index];
        final stocks = product.getProductStocksUnit(unit.id);
        final price = product.getDefaultPriceUnit(unit.id);
        return ProductStockCard(
          unit: unit,
          stocks: stocks,
          price: price,
          onSequence: () =>
              _showEditStockSequenceDialog(context, stocks: stocks, unit: unit),
          onAdd: () => _showAddStockDialog(context, unit: unit, price: price),
          onEdit: (stock) => _showEditStockDialog(context,
              unit: unit, price: price, stock: stock),
          onQuantity: (stock) =>
              _showEditStockQuantityDialog(context, stock: stock),
          onAdjust: (stock) =>
              _showStockAdjustmentDialog(context, stock: stock),
        );
      },
    );
  }

  void _showAddPriceDialog(
    BuildContext context, {
    required ProductUnit unit,
    required List<ProductPrice> prices,
  }) {
    ProductPriceWidget.show(
      context,
      unit: unit,
      prices: prices,
      onComplete: (price) {
        widget.onEdit();
      },
    );
  }

  void _showEditPriceDialog(
    BuildContext context, {
    required ProductUnit unit,
    required ProductPrice price,
    required List<ProductPrice> prices,
  }) {
    ProductPriceWidget.show(
      context,
      unit: unit,
      prices: prices,
      price: price,
      onComplete: (price) {
        widget.onEdit();
      },
    );
  }

  void _showEditUnitDialog(
    BuildContext context, {
    required Product product,
    required ProductUnit unit,
  }) {
    ProductUnitWidget.show(
      context,
      productId: unit.productId,
      unit: unit,
      // pos-api's rules (product.go UpdateProductUnitById): it answered a
      // change to either in English, after the form had let it be typed.
      isMain: unit.unit == product.unit,
      sizeFixed: product.getProductStocksUnit(unit.id).isNotEmpty,
      onComplete: (unit) {
        widget.onEdit();
      },
    );
  }

  Widget _addUnitRow(BuildContext context, Product product) {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () => ProductUnitWidget.show(
          context,
          productId: product.id,
          onComplete: (_) => widget.onEdit(),
        ),
        child: Text(
          'เพิ่มหน่วยนับ',
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 16.0,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _showAddStockDialog(
    BuildContext context, {
    required ProductUnit unit,
    required ProductPrice price,
  }) {
    ProductStockWidget.show(
      context,
      price: price,
      unit: unit,
      onComplete: (stock) {
        widget.onEdit();
      },
    );
  }

  void _showEditStockDialog(
    BuildContext context, {
    required ProductUnit unit,
    required ProductPrice price,
    required ProductStock stock,
  }) {
    ProductStockWidget.show(
      context,
      price: price,
      stock: stock,
      unit: unit,
      onComplete: (stock) {
        widget.onEdit();
      },
    );
  }

  void _showEditStockQuantityDialog(
    BuildContext context, {
    required ProductStock stock,
  }) {
    showStockQuantityDialog(context, stock: stock, onComplete: (_) {
      widget.onEdit();
    });
  }

  void _showStockAdjustmentDialog(
    BuildContext context, {
    required ProductStock stock,
  }) {
    StockAdjustmentWidget.show(
      context,
      stock: stock,
      onComplete: () {
        widget.onEdit();
      },
    );
  }

  void _showEditStockSequenceDialog(
    BuildContext context, {
    required List<ProductStock> stocks,
    required ProductUnit unit,
  }) {
    showCenterDialog(
      context: context,
      builder: (context) => ProductStockSequenceWidget(
        stocks: stocks,
        unit: unit.unit,
        onComplete: (stock) {
          widget.onEdit();
        },
      ),
    );
  }
}
