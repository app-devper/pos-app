// Flutter imports:
import 'package:flutter/material.dart';

// Project imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/app_shell_tabs.dart';
import 'package:design_system/widgets/responsive.dart';

/// One entry in the shell's navigation.
class AppShellItem {
  final String id;
  final String label;
  final IconData icon;

  /// What a narrow tab bar shows in place of [label].
  final String? shortLabel;

  const AppShellItem({
    required this.id,
    required this.label,
    required this.icon,
    this.shortLabel,
  });
}

/// How the shell offers its sections.
enum AppShellNavigation {
  /// A collapsible sidebar; a drawer on a narrow viewport.
  sidebar,

  /// Tabs across the top; a bar along the bottom of a narrow viewport.
  tabs,
}

/// Application frame with a collapsible sidebar.
///
/// On a wide viewport the sidebar is part of the layout and its width animates
/// between expanded and a collapsed icon rail. On a narrow one the same panel
/// slides in over the content behind a scrim, so navigation behaves the way a
/// drawer is expected to on a phone.
class AppShell extends StatefulWidget {
  final String title;
  final String brand;
  final List<AppShellItem> items;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final Widget child;
  final List<Widget> actions;

  /// Built with the collapsed state so the host can drop labels in the rail,
  /// the way the nav items do. A plain widget would wrap one glyph per line.
  final Widget Function(bool collapsed)? sidebarFooter;
  final Widget? floatingActionButton;

  /// Start docked-and-expanded or as an icon rail. Null follows the form
  /// factor, which suits a host whose sidebar is the only navigation.
  final bool? initiallyExpanded;

  /// Set false when each section draws its own header. The bar still appears
  /// on a narrow viewport, where it is the only way to reach the drawer.
  final bool showTopBar;

  /// What system Back (Android's button, the browser's) does once the drawer
  /// is closed, such as going to the host's first section. Null leaves Back
  /// to the route: it pops, or on the first route leaves the app. An open
  /// drawer is always closed first, and nothing else happens.
  final VoidCallback? onBack;

  /// False for a page pushed over the host's own: a narrow viewport then
  /// shows the page alone, with no menu bar or drawer (its own bar leads
  /// back), while a wide one keeps the side menu beside it.
  final bool showDrawer;

  /// Sidebar or tabs. The tabs draw no title bar and no sidebar, so
  /// [title], [showTopBar], [initiallyExpanded] and [sidebarFooter] do
  /// nothing there; [accountMenu] sits behind an account button instead.
  final AppShellNavigation navigation;
  final List<AppShellAction> accountMenu;

  /// Who is signed in, named at the top of the account menu; null names
  /// no one.
  final String? accountName;

  const AppShell({
    super.key,
    required this.title,
    required this.brand,
    required this.items,
    required this.selectedId,
    required this.onSelect,
    required this.child,
    this.actions = const [],
    this.sidebarFooter,
    this.floatingActionButton,
    this.initiallyExpanded,
    this.showTopBar = true,
    this.onBack,
    this.showDrawer = true,
    this.navigation = AppShellNavigation.sidebar,
    this.accountMenu = const [],
    this.accountName,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  static const _expandedWidth = 256.0;
  static const _railWidth = 72.0;
  static const _duration = Duration(milliseconds: 220);
  static const _curve = Curves.easeInOutCubic;

  /// Desktop: expanded vs icon rail. Mobile: drawer shown vs hidden.
  ///
  /// Null until the user touches the toggle, so the default can follow the
  /// form factor: a docked sidebar starts open, a drawer starts hidden.
  bool? _open;

  bool _isOpen(bool isMobile) =>
      _open ?? (isMobile ? false : (widget.initiallyExpanded ?? true));

  void _toggle(bool isMobile) => setState(() => _open = !_isOpen(isMobile));

  @override
  Widget build(BuildContext context) {
    final isMobile = Responsive.isMobile(context);
    if (widget.navigation == AppShellNavigation.tabs) {
      return _buildTabs(isMobile);
    }
    final drawerOpen = isMobile && widget.showDrawer && _isOpen(true);
    return PopScope<Object?>(
      canPop: !drawerOpen && widget.onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (drawerOpen) {
          _toggle(true);
        } else {
          widget.onBack?.call();
        }
      },
      child: isMobile ? _buildMobile(context) : _buildDesktop(context),
    );
  }

  /// Tabs have no drawer to close first: Back goes straight to [onBack].
  Widget _buildTabs(bool isMobile) {
    return PopScope<Object?>(
      canPop: widget.onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onBack?.call();
      },
      // A page pushed over the host stands alone on a narrow viewport.
      child: isMobile && !widget.showDrawer
          ? widget.child
          : AppShellTabsFrame(
              brand: widget.brand,
              items: widget.items,
              selectedId: widget.selectedId,
              onSelect: widget.onSelect,
              accountMenu: widget.accountMenu,
              accountName: widget.accountName,
              actions: widget.actions,
              floatingActionButton: widget.floatingActionButton,
              isMobile: isMobile,
              child: widget.child,
            ),
    );
  }

  Widget _buildDesktop(BuildContext context) {
    final open = _isOpen(false);
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.surface,
      floatingActionButton: widget.floatingActionButton,
      // The whole frame keeps clear of the system bars, so no screen has to.
      body: SafeArea(
        child: Row(
          children: [
            AnimatedContainer(
              duration: _duration,
              curve: _curve,
              width: open ? _expandedWidth : _railWidth,
              child: _Sidebar(
                brand: widget.brand,
                items: widget.items,
                selectedId: widget.selectedId,
                collapsed: !open,
                onSelect: widget.onSelect,
                onToggle: () => _toggle(false),
                footer: widget.sidebarFooter?.call(!open),
              ),
            ),
            Expanded(
              child: Column(
                children: [
                  if (widget.showTopBar)
                    _TopBar(title: widget.title, actions: widget.actions),
                  Expanded(child: widget.child),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobile(BuildContext context) {
    if (!widget.showDrawer) return widget.child;
    final open = _isOpen(true);
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.surface,
      // The drawer sits above the content, so the action must not float over
      // the scrim while it is open.
      floatingActionButton: open ? null : widget.floatingActionButton,
      // The whole frame keeps clear of the status bar, so no screen has to.
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _TopBar(
                  title: widget.showTopBar ? widget.title : '',
                  actions: widget.actions,
                  onMenu: () => _toggle(true),
                ),
                Expanded(child: widget.child),
              ],
            ),
            // Scrim fades with the panel and swallows taps only while open.
            IgnorePointer(
              ignoring: !open,
              child: AnimatedOpacity(
                duration: _duration,
                curve: _curve,
                opacity: open ? 1 : 0,
                child: GestureDetector(
                  onTap: () => _toggle(true),
                  child: Container(color: Colors.black.withValues(alpha: 0.4)),
                ),
              ),
            ),
            AnimatedPositioned(
              duration: _duration,
              curve: _curve,
              top: 0,
              bottom: 0,
              left: open ? 0 : -_expandedWidth,
              width: _expandedWidth,
              child: Material(
                elevation: 8,
                child: _Sidebar(
                  brand: widget.brand,
                  items: widget.items,
                  selectedId: widget.selectedId,
                  collapsed: false,
                  onSelect: (id) {
                    _toggle(true);
                    widget.onSelect(id);
                  },
                  onToggle: () => _toggle(true),
                  footer: widget.sidebarFooter?.call(false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final List<Widget> actions;
  final VoidCallback? onMenu;

  const _TopBar({required this.title, required this.actions, this.onMenu});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(color: colors.surface),
      child: Row(
        children: [
          if (onMenu != null)
            IconButton(
              icon: const Icon(Icons.menu),
              tooltip: 'เมนู',
              onPressed: onMenu,
            ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          ...actions,
        ],
      ),
    );
  }
}

class _Sidebar extends StatelessWidget {
  final String brand;
  final List<AppShellItem> items;
  final String selectedId;
  final bool collapsed;
  final ValueChanged<String> onSelect;
  final VoidCallback onToggle;
  final Widget? footer;

  const _Sidebar({
    required this.brand,
    required this.items,
    required this.selectedId,
    required this.collapsed,
    required this.onSelect,
    required this.onToggle,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.sidebarSurface,
        border: Border(
          right: BorderSide(color: colors.border.withValues(alpha: 0.5)),
        ),
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _header(context),
            const SizedBox(height: AppSpacing.sm),
            if (!collapsed)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Text(
                  "พื้นที่ทำงาน",
                  style: TextStyle(fontSize: 12, color: colors.textSecondary),
                ),
              ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                children: [
                  for (final item in items)
                    _NavItem(
                      item: item,
                      selected: item.id == selectedId,
                      collapsed: collapsed,
                      onTap: () => onSelect(item.id),
                    ),
                ],
              ),
            ),
            if (footer != null) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: footer,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return SizedBox(
      height: 60,
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.sm),
          // The label disappears before the panel finishes narrowing, which
          // keeps it from being clipped mid-animation.
          Expanded(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 120),
              opacity: collapsed ? 0 : 1,
              child: Text(
                brand,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.view_sidebar_outlined, size: 21),
            tooltip: collapsed ? 'ขยายเมนู' : 'ย่อเมนู',
            onPressed: onToggle,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final AppShellItem item;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  const _NavItem({
    required this.item,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppSidebarAction(
      label: item.label,
      icon: item.icon,
      collapsed: collapsed,
      selected: selected,
      onTap: onTap,
    );
  }
}

/// Shared navigation and account action for every Devper application.
class AppSidebarAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool collapsed;
  final bool selected;
  final VoidCallback onTap;

  /// Draws the icon and label in this colour instead of the sidebar's own,
  /// for an action that stands apart, such as logging out.
  final Color? color;

  const AppSidebarAction({
    super.key,
    required this.label,
    required this.icon,
    required this.collapsed,
    required this.onTap,
    this.selected = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final foreground = color ?? colors.sidebarForeground;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          label: label,
          button: true,
          selected: selected,
          child: Material(
            color: selected ? colors.sidebarSelected : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onTap,
              child: SizedBox(
                height: 48,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      children: [
                        Icon(icon, size: 20, color: foreground),
                        if (!collapsed && constraints.maxWidth > 80) ...[
                          const SizedBox(width: 12),
                          Expanded(
                            child: ExcludeSemantics(
                              child: Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: foreground,
                                  fontSize: 14,
                                  fontWeight: selected
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
