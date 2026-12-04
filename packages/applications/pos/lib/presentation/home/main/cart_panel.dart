// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:common/core/ext/number_ext.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/radius.dart';
import 'package:design_system/theme/text_styles.dart';
import 'package:design_system/widgets/app_card.dart';

// Project imports:
import 'package:pos/domain/model/customer/customer.dart';
import 'package:pos/presentation/home/main/cart_widget.dart';

/// The cart column of the selling screen: which cart is open, its lines as
/// cards, the sale's customer and controlled-drug details, the totals, and
/// the one button that takes payment.
///
/// It draws what it is given: the selling page owns the cart and what each
/// tap does.
class CartPanel extends StatelessWidget {
  /// The net total's amount, for a test to read what the cart prints.
  static const Key netTotalKey = Key('cart-net-total');

  /// From this height up the details and totals stay in view; below it
  /// they scroll with the lines.
  static const double _pinDetailsFrom = 680;

  static const double _gutter = 12;
  static const double _lineGap = 6;
  static const double _payHeight = 64;

  /// The open cart, counted from 1.
  final int cartNumber;
  final int lineCount;
  final IndexedWidgetBuilder lineBuilder;
  final double total;

  /// The sale's customer; null until one is chosen.
  final Customer? customer;

  /// What the controlled-drug details say; null when none are given.
  final String? complianceSummary;

  final VoidCallback onChooseCustomer;
  final VoidCallback onRemoveCustomer;
  final VoidCallback onCompliance;
  final VoidCallback onPay;

  const CartPanel({
    super.key,
    required this.cartNumber,
    required this.lineCount,
    required this.lineBuilder,
    required this.total,
    required this.customer,
    required this.complianceSummary,
    required this.onChooseCustomer,
    required this.onRemoveCustomer,
    required this.onCompliance,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          const Divider(height: 1),
          // An empty cart has no columns to head.
          if (lineCount > 0) _columnTitles(context),
          Expanded(
            child: constraints.maxHeight >= _pinDetailsFrom
                ? _pinnedBody()
                : _scrollingBody(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(_gutter, 8, _gutter, _gutter),
            child: _payButton(context),
          ),
        ],
      ),
    );
  }

  /// A column tall enough for both: the lines scroll, and the sale's details
  /// and totals stay in view under them.
  Widget _pinnedBody() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: CustomScrollView(slivers: [_lines()])),
        _details(),
      ],
    );
  }

  /// A short one (a phone's cart, a large text size, a phone on its side):
  /// the lines, then the details and totals at the foot of what is left,
  /// scrolling as one where there is not room for both.
  Widget _scrollingBody() {
    return CustomScrollView(
      slivers: [
        _lines(),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _details(),
          ),
        ),
      ],
    );
  }

  /// The sale's customer and controlled-drug cards, and its totals.
  Widget _details() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(_gutter, 0, _gutter, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppCard(
            padding: EdgeInsets.zero,
            child: CartCustomerTile(
              customer: customer,
              onChoose: onChooseCustomer,
              onRemove: onRemoveCustomer,
            ),
          ),
          const SizedBox(height: _lineGap),
          AppCard(padding: EdgeInsets.zero, child: _complianceTile()),
          const SizedBox(height: 8),
          _CartTotalRow(label: 'ราคาเฉพาะสินค้า', value: _money(total)),
          const _CartTotalRow(label: 'ส่วนลด (%)', value: '-'),
          _CartTotalRow(
            label: 'ยอดรวมสุทธิ',
            value: _money(total),
            valueKey: netTotalKey,
            emphasised: true,
          ),
        ],
      ),
    );
  }

  static String _money(double amount) => '฿${formatDouble(amount)}';

  Widget _header() {
    return Row(children: [
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          // A header node of its own: on the web a text merged into a
          // node with children is not written into the page.
          child: Semantics(
            container: true,
            header: true,
            child: Text(
              'ตะกร้าสินค้า #$cartNumber',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    ]);
  }

  /// What each part of a line is: รายการ, จำนวน, ราคา.
  Widget _columnTitles(BuildContext context) {
    final style = TextStyle(
      fontSize: 12,
      height: 1.4,
      color: AppColors.of(context).textSecondary,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(_gutter + 12, 8, _gutter + 12, 4),
      child: Row(
        children: [
          Expanded(child: Text('รายการ', style: style)),
          SizedBox(
            width: 100,
            child: Text('จำนวน', textAlign: TextAlign.center, style: style),
          ),
          SizedBox(
            width: 100,
            child: Text('ราคา', textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }

  Widget _lines() {
    if (lineCount == 0) {
      return SliverToBoxAdapter(child: Builder(builder: _emptyInvitation));
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(_gutter, 0, _gutter, _gutter),
      sliver: SliverList.separated(
        itemCount: lineCount,
        separatorBuilder: (_, __) => const SizedBox(height: _lineGap),
        itemBuilder: (context, index) => AppCard(
          padding: EdgeInsets.zero,
          child: lineBuilder(context, index),
        ),
      ),
    );
  }

  /// What an empty cart shows where its lines go: how to add the first.
  Widget _emptyInvitation(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _gutter, vertical: 32),
      child: Column(
        children: [
          Icon(Icons.qr_code_scanner, size: 40, color: colors.textSecondary),
          const SizedBox(height: 12),
          Text(
            'สแกนบาร์โค้ด หรือแตะสินค้าเพื่อเพิ่มลงตะกร้า',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: colors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _complianceTile() {
    final summary = complianceSummary;
    return Builder(builder: (context) {
      final colors = AppColors.of(context);
      return ListTile(
        dense: true,
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: colors.surfaceSunken,
          foregroundColor: colors.textPrimary,
          child: const Icon(Icons.medical_information_outlined, size: 20),
        ),
        title: const Text('ข้อมูลยาควบคุม', style: TextStyle(fontSize: 15)),
        subtitle: Text(
          summary == null ? 'ไม่บังคับ ระบุเมื่อจำเป็น' : 'ระบุแล้ว: $summary',
          style: const TextStyle(fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14),
        onTap: onCompliance,
      );
    });
  }

  Widget _payButton(BuildContext context) {
    final colors = AppColors.of(context);
    final empty = lineCount == 0;
    return ElevatedButton(
      onPressed: empty ? null : onPay,
      style: ElevatedButton.styleFrom(
        backgroundColor: colors.primaryFill,
        foregroundColor: colors.onPrimaryFill,
        disabledBackgroundColor: colors.surfaceSunken,
        disabledForegroundColor: colors.textSecondary,
        minimumSize: const Size(double.infinity, _payHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            empty ? "เลือกสินค้าเพื่อเริ่มขาย" : "ชำระเงิน ($lineCount รายการ)",
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          Text(
            _money(total),
            style: AppText.money(const TextStyle(
              height: 1.4,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            )),
          ),
        ],
      ),
    );
  }
}

/// One of the cart's totals, read as one line: its label, then its amount.
class _CartTotalRow extends StatelessWidget {
  final String label;
  final String value;
  final Key? valueKey;
  final bool emphasised;

  const _CartTotalRow({
    required this.label,
    required this.value,
    this.valueKey,
    this.emphasised = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final style = TextStyle(
      fontSize: emphasised ? 18 : 14,
      fontWeight: emphasised ? FontWeight.bold : FontWeight.normal,
      color: emphasised ? colors.textPrimary : colors.textSecondary,
    );
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            const SizedBox(width: 8),
            Text(value, key: valueKey, style: AppText.money(style)),
          ],
        ),
      ),
    );
  }
}
