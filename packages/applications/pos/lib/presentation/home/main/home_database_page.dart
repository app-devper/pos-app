// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/widgets/app_card.dart';
import 'package:um/presentation/constants.dart';

// Project imports:
import 'package:pos/localizations/language/languages.dart';
import 'package:pos/presentation/constants.dart';

/// One card of the จัดการ hub.
@immutable
class ManageEntry {
  final IconData icon;
  final String title;
  final String line;
  final String route;

  const ManageEntry({
    required this.icon,
    required this.title,
    required this.line,
    required this.route,
  });
}

/// The "จัดการ" landing page: a card for each list it holds. Each card
/// pushes its page on top of this one, so Back (the arrow, Android's
/// button, the browser's) returns here.
class HomeDatabasePage extends StatelessWidget {
  /// From this width the cards sit four to a row; below it, two.
  static const double _wideFrom = 720;
  static const int _wideColumns = 4;
  static const int _narrowColumns = 2;
  static const double _gap = 12;
  static const double _cardHeight = 132;

  const HomeDatabasePage({super.key});

  static List<ManageEntry> entries(Languages strings) => [
        ManageEntry(
          icon: Icons.store_outlined,
          title: strings.manageStore,
          line: strings.manageStoreLine,
          route: supplierRoute,
        ),
        ManageEntry(
          icon: Icons.person_outline,
          title: strings.manageCustomers,
          line: strings.manageCustomersLine,
          route: customersRoute,
        ),
        ManageEntry(
          icon: Icons.account_box_outlined,
          title: strings.manageUsers,
          line: strings.manageUsersLine,
          route: routeUsers,
        ),
        ManageEntry(
          icon: Icons.receipt_long_outlined,
          title: strings.manageReceipts,
          line: strings.manageReceiptsLine,
          route: receivesRoute,
        ),
        ManageEntry(
          icon: Icons.fact_check_outlined,
          title: strings.manageStockCounts,
          line: strings.manageStockCountsLine,
          route: stockCountsRoute,
        ),
        ManageEntry(
          icon: Icons.local_shipping_outlined,
          title: strings.manageSuppliers,
          line: strings.manageSuppliersLine,
          route: suppliersRoute,
        ),
        ManageEntry(
          icon: Icons.category_outlined,
          title: strings.manageCategories,
          line: strings.manageCategoriesLine,
          route: categoriesRoute,
        ),
        ManageEntry(
          icon: Icons.event_busy_outlined,
          title: strings.manageExpiring,
          line: strings.manageExpiringLine,
          route: productExpiredRoute,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final items = entries(Languages.of(context));
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= _wideFrom
          ? _wideColumns
          : _narrowColumns;
      return GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          mainAxisSpacing: _gap,
          crossAxisSpacing: _gap,
          mainAxisExtent:
              MediaQuery.textScalerOf(context).scale(_cardHeight),
        ),
        itemCount: items.length,
        itemBuilder: (context, i) => _ManageCard(entry: items[i]),
      );
    });
  }
}

class _ManageCard extends StatelessWidget {
  final ManageEntry entry;

  const _ManageCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    void open() => Navigator.pushNamed(context, entry.route);
    // One button named by its title alone, as it was as a tile: Android and
    // the web join a hint to the name, and the end-to-end flows find the
    // card by its title exactly. The line is for the eye.
    return Semantics(
      container: true,
      button: true,
      label: entry.title,
      onTap: open,
      excludeSemantics: true,
      child: AppCard(
        onTap: open,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(entry.icon, size: 24, color: colors.textPrimary),
            const SizedBox(height: 12),
            Text(
              entry.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text(
              entry.line,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
