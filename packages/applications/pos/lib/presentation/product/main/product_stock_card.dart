// Flutter imports:
import 'package:design_system/theme/radius.dart';
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/date_ext.dart';
import 'package:common/core/ext/number_ext.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/spacing.dart';

// Project imports:
import 'package:pos/domain/model/product/product.dart';
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/core/lot_name.dart';

/// One unit's card on the product's stock tab: the total on hand, then a
/// column per figure with one row per lot (its number included), and the
/// actions on each lot.
class ProductStockCard extends StatelessWidget {
  final ProductUnit unit;
  final List<ProductStock> stocks;

  /// The unit's General price, shown where a lot has no price of its own.
  final ProductPrice price;
  final VoidCallback onSequence;
  final VoidCallback onAdd;
  final ValueChanged<ProductStock> onEdit;
  final ValueChanged<ProductStock> onQuantity;
  final ValueChanged<ProductStock> onAdjust;

  const ProductStockCard({
    super.key,
    required this.unit,
    required this.stocks,
    required this.price,
    required this.onSequence,
    required this.onAdd,
    required this.onEdit,
    required this.onQuantity,
    required this.onAdjust,
  });

  static const _figure = TextStyle(fontSize: 16.0);
  static const _boldFigure =
      TextStyle(fontSize: 16.0, fontWeight: FontWeight.bold);

  @override
  Widget build(BuildContext context) {
    final total = stocks.fold(0, (sum, stock) => sum + stock.quantity);
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),
            const SizedBox(height: 4.0),
            Text(
              'คงเหลือรวมทั้งหมด: $total ${unit.unit}',
              style: TextStyle(
                fontSize: 16.0,
                color: AppColors.of(context).textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const Divider(),
            _buildTable(context),
          ],
        ),
      ),
    );
  }

  /// The columns spread over the card's width; where they need more (a
  /// phone, a long lot number) the table scrolls sideways, so every figure
  /// stays whole and each lot stays on one line across the columns.
  Widget _buildTable(BuildContext context) {
    return _SidewaysTable(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: _spaced(_buildColumns(context)),
      ),
    );
  }

  /// [columns] with a gap between each, so they never touch when scrolled.
  static List<Widget> _spaced(List<Widget> columns) => [
        for (final (index, column) in columns.indexed) ...[
          if (index > 0) const SizedBox(width: _columnGap),
          column,
        ],
      ];

  static const _columnGap = 16.0;

  Widget _buildHeader(BuildContext context) {
    return Row(children: [
      Text(
        unit.unit,
        style: const TextStyle(fontSize: 24.0, fontWeight: FontWeight.bold),
      ),
      const Spacer(),
      _action(context, 'จัดเรียงสต็อก', onSequence),
      _action(context, 'เพิ่มสต็อก', onAdd),
    ]);
  }

  Widget _action(BuildContext context, String label, VoidCallback onPressed) {
    return TextButton(
      onPressed: onPressed,
      child: Text(
        label,
        style: TextStyle(
          color: Theme.of(context).colorScheme.primary,
          fontSize: 16.0,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  List<Widget> _buildColumns(BuildContext context) {
    return [
      _column(context, 'นำเข้าเมื่อ', CrossAxisAlignment.start,
          (stock) => _importDate(context, stock)),
      _column(context, 'ล็อต', CrossAxisAlignment.start,
          (stock) => Text(stock.lotNumber, style: _figure)),
      _column(context, 'วันหมดอายุ', CrossAxisAlignment.center,
          (stock) => Text(stock.expireDate.formatShortDate(), style: _figure)),
      _column(context, 'ต้นทุน', CrossAxisAlignment.end,
          (stock) => _amount(context, stock.costPrice, unit.costPrice)),
      _column(context, 'ราคาขาย', CrossAxisAlignment.end,
          (stock) => _amount(context, stock.price, price.price)),
      _column(context, 'นำเข้า', CrossAxisAlignment.center,
          (stock) => Text('${stock.import}x', style: _boldFigure)),
      _column(context, 'คงเหลือ', CrossAxisAlignment.center,
          (stock) => _onHand(context, stock)),
      _adjustColumn(context),
    ];
  }

  Widget _column(BuildContext context, String label,
      CrossAxisAlignment alignment, Widget Function(ProductStock) row) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14.0,
            color: AppColors.of(context).textSecondary,
          ),
        ),
        const SizedBox(height: 4.0),
        ...stocks.map(row),
      ],
    );
  }

  Widget _importDate(BuildContext context, ProductStock stock) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(stock.importDate.formatShortDate(), style: _figure),
        const SizedBox(width: 4.0),
        InkWell(
          onTap: () => onEdit(stock),
          child: Text(
            'แก้ไข',
            semanticsLabel:
                Languages.of(context).editLot(_lotName(context, stock)),
            style: TextStyle(
              fontSize: 14.0,
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        )
      ],
    );
  }

  /// The lot as its controls name it: a lot with no number by its row.
  String _lotName(BuildContext context, ProductStock stock) => lotName(
        Languages.of(context),
        stock.lotNumber,
        row: stocks.indexOf(stock) + 1,
        importDate: stock.importDate.formatShortDate(),
      );

  /// The lot's own amount, or the unit's (greyed) when the lot has none.
  Widget _amount(BuildContext context, double own, double fallback) {
    if (own > 0) return Text('฿${formatDouble(own)}', style: _boldFigure);
    return Text(
      '฿${formatDouble(fallback)}',
      style: TextStyle(
        fontSize: 16.0,
        color: AppColors.of(context).textSecondary,
      ),
    );
  }

  Widget _onHand(BuildContext context, ProductStock stock) {
    return InkWell(
      onTap: () => onQuantity(stock),
      child: Text(
        '${stock.quantity}x',
        semanticsLabel:
            '${stock.quantity}x ${Languages.of(context).lotOnHand(_lotName(context, stock))}',
        style: const TextStyle(
          fontSize: 16.0,
          fontWeight: FontWeight.bold,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  Widget _adjustColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 22.0),
        ...stocks.map(
          (stock) => SizedBox(
            width: AppSpacing.minTouchTarget,
            height: AppSpacing.minTouchTarget,
            child: IconButton(
              padding: EdgeInsets.zero,
              splashRadius: 16,
              icon: const Icon(Icons.tune, size: 18),
              tooltip:
                  Languages.of(context).adjustLot(_lotName(context, stock)),
              onPressed: () => onAdjust(stock),
            ),
          ),
        ),
      ],
    );
  }
}

/// A table at least as wide as its card that scrolls sideways when it is
/// wider. Its scrollbar thumb shows whenever it does, under the rows: on a
/// phone the on-hand quantity and the adjust control are past the right
/// edge, and nothing else would say so (a touch screen shows no scrollbar,
/// and a mouse cannot drag the row itself, only the thumb).
class _SidewaysTable extends StatefulWidget {
  final Widget child;

  const _SidewaysTable({required this.child});

  @override
  State<_SidewaysTable> createState() => _SidewaysTableState();
}

class _SidewaysTableState extends State<_SidewaysTable> {
  final _scroll = ScrollController();

  static const _thumbRoom = 12.0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Scrollbar(
        controller: _scroll,
        thumbVisibility: true,
        interactive: true,
        child: SingleChildScrollView(
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: _thumbRoom),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
