import 'dart:async';

// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:um/presentation/constants.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/presentation/home/main/cart_page.dart';
import 'package:pos/presentation/home/main/home_database_page.dart';
import 'package:pos/presentation/home/main/home_view_model.dart';
import 'package:pos/presentation/home/main/menu_event.dart';
import 'package:pos/presentation/home/main/pos_shell.dart';
import 'package:pos/presentation/home/main/section_switcher.dart';
import 'package:pos/presentation/order/main/order_page.dart';
import 'package:pos/presentation/product/main/product_page.dart';

class HomePage extends StatefulWidget {
  /// The tab to open first (see [posMenuItems]); null opens
  /// selling.
  final String? section;

  const HomePage({super.key, this.section});

  @override
  State<StatefulWidget> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _viewNode = FocusNode();

  late HomeViewModel _viewModel;
  late StreamSubscription<void> _loggedOut;

  /// An admin-only section asked for by [HomePage.section], opened once
  /// the role is known to be an admin's; selling shows until then.
  late MenuEvent? _pendingSection = _requestedAdminSection();

  late MenuEvent _menuEvent =
      _pendingSection == null ? menuEventOf(widget.section) : MenuEvent.home;

  /// The page the shown section was built as: renewed whenever the section
  /// changes, so a page still fading out (or one gone since) cannot set
  /// [_sectionBack].
  Object _shownPage = Object();
  bool _isAdmin = false;
  String? _accountName;

  /// Back within the current section (a product's detail to the list), or
  /// null when the section shows its first page.
  VoidCallback? _sectionBack;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<HomeViewModel>();
    _viewModel.state.addListener(_onStateChanged);
    _loggedOut = _viewModel.loggedOut.listen(_onLoggedOut);
    _viewModel.prepareData();
    _viewModel.loadAccountName();
    _viewModel.loadCategories();
  }

  MenuEvent? _requestedAdminSection() {
    final requested = menuEventOf(widget.section);
    return isAdminOnly(requested) ? requested : null;
  }

  /// A section the role may not see is never shown: it gives way to
  /// selling.
  void _onStateChanged() {
    setState(() {
      final state = _viewModel.state.value;
      _accountName = state.userName;
      // The name can come back first: until the role does, a section asked
      // for by address stays pending.
      if (!state.roleKnown) return;
      _isAdmin = state.isAdmin;
      final pending = _pendingSection;
      if (_isAdmin && pending != null) _show(pending);
      _pendingSection = null;
      if (!_isAdmin && isAdminOnly(_menuEvent)) _show(MenuEvent.home);
    });
  }

  void _onLoggedOut(void _) {
    if (mounted) Navigator.popAndPushNamed(context, routeLogin);
  }

  @override
  void dispose() {
    _viewModel.state.removeListener(_onStateChanged);
    _loggedOut.cancel();
    _viewModel.dispose();
    _viewNode.dispose();
    super.dispose();
  }

  String get _selectedId => _menuEvent.name;

  /// Opens the section [id]; the one already shown stays as it is, its
  /// inner page and Back target with it.
  void _onSelect(String id) {
    if (_pendingSection == null && menuEventOf(id) == _menuEvent) return;
    setState(() {
      _pendingSection = null;
      _show(menuEventOf(id));
    });
  }

  /// Shows [section] from its first page, as a new page with no Back of
  /// its own yet. Call inside setState.
  void _show(MenuEvent section) {
    if (section == _menuEvent) return;
    _menuEvent = section;
    _shownPage = Object();
    _sectionBack = null;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).requestFocus(_viewNode),
      child: PosShell(
        isAdmin: _isAdmin,
        selectedId: _selectedId,
        onSelect: _onSelect,
        onLogout: _viewModel.logout,
        onBack: _onBack,
        accountName: _accountName,
        child: SectionSwitcher(section: _menuEvent, child: _buildPage()),
      ),
    );
  }

  /// Back steps out of the section's inner page first; from another
  /// section it goes to selling; from selling it leaves the app (null).
  VoidCallback? get _onBack {
    if (_sectionBack case final back?) return back;
    if (_menuEvent == MenuEvent.home) return null;
    return () => _onSelect('home');
  }

  /// A Back target reported by [page]; only the page shown now may set it.
  void _onSectionBackChanged(Object page, VoidCallback? back) {
    if (!mounted || !identical(page, _shownPage)) return;
    setState(() => _sectionBack = back);
  }

  Widget _buildPage() {
    switch (_menuEvent) {
      case MenuEvent.home:
        return const CartPage();
      case MenuEvent.order:
        return const OrderPage();
      case MenuEvent.product:
        final page = _shownPage;
        return ProductsPage(
            onBackChanged: (back) => _onSectionBackChanged(page, back));
      case MenuEvent.database:
        return const HomeDatabasePage();
    }
  }
}
