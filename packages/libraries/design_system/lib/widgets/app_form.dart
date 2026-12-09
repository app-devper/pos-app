// Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Project imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/radius.dart';
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/app_card.dart';
import 'package:design_system/widgets/page_container.dart';
import 'package:design_system/widgets/title_bar.dart';

/// The widest a form grows on a wide screen.
const double appFormMaxWidth = 640;

const double _focusedBorderWidth = 1.5;

/// Digits and one `.`, for money. Pair with
/// `TextInputType.numberWithOptions(decimal: true)`.
final List<TextInputFormatter> moneyInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
  _SingleDotFormatter(),
];

/// Digits only, for whole numbers.
final List<TextInputFormatter> wholeNumberFormatters = [
  FilteringTextInputFormatter.digitsOnly,
];

/// Refuses an edit that would leave more than one `.` in the text.
class _SingleDotFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final dots = '.'.allMatches(newValue.text).length;
    return dots > 1 ? oldValue : newValue;
  }
}

/// The one field style of every form: the theme's filled `surfaceSunken`,
/// card corners, a visible focus border and an error border, a label that
/// always floats, and no fixed height so error text has room.
///
/// A field that sits in a row already named by its neighbour (a list tile's
/// title) leaves [label] null and may set [dense] for a compact box.
InputDecoration appFieldDecoration(
  BuildContext context, {
  String? label,
  bool dense = false,
  String? hint,
  String? helper,
  Widget? suffix,
  Widget? prefix,
}) {
  final colors = AppColors.of(context);
  final radius = BorderRadius.circular(AppRadius.card);
  OutlineInputBorder border(BorderSide side) =>
      OutlineInputBorder(borderRadius: radius, borderSide: side);
  const none = BorderSide.none;
  final focused = BorderSide(
    color: colors.textSecondary,
    width: _focusedBorderWidth,
  );
  final error = BorderSide(color: colors.statusDangerText);
  final focusedError = BorderSide(
    color: colors.statusDangerText,
    width: _focusedBorderWidth,
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    suffixIcon: suffix,
    prefixIcon: prefix,
    filled: true,
    fillColor: colors.surfaceSunken,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    isDense: dense,
    contentPadding: dense
        ? const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.sm,
          )
        : null,
    border: border(none),
    enabledBorder: border(none),
    disabledBorder: border(none),
    focusedBorder: border(focused),
    errorBorder: border(error),
    focusedErrorBorder: border(focusedError),
    errorStyle: TextStyle(color: colors.statusDangerText),
  );
}

/// A titled card of fields, with even gaps between its children.
class AppFormSection extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;

  const AppFormSection({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ),
          ],
          for (final child in children) ...[
            const SizedBox(height: AppSpacing.md),
            child,
          ],
        ],
      ),
    );
  }
}

/// A full-page form: a [TitleBar] header (back at the left, [actionLabel] at
/// the right), then a scrolling, centred, at most 640 px wide [Form].
///
/// [onAction] runs only once `formKey` validates. With [isDirty], leaving
/// (the back button or the system gesture) asks before throwing edits away.
/// [danger] sits at the end, under the last section.
class AppFormPage extends StatefulWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onBack;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final Widget? danger;
  final bool Function()? isDirty;

  const AppFormPage({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.onBack,
    required this.formKey,
    required this.children,
    this.danger,
    this.isDirty,
  });

  @override
  State<AppFormPage> createState() => _AppFormPageState();
}

class _AppFormPageState extends State<AppFormPage> {
  bool _discarded = false;

  Future<void> _back() async {
    final dirty = widget.isDirty;
    if (dirty == null) {
      widget.onBack();
      return;
    }
    if (!_discarded && dirty()) {
      final discard = await _confirmDiscard(context);
      if (!discard || !mounted) return;
    }
    _releaseThenGoBack();
  }

  /// The PopScope lets go once rebuilt, so the caller's onBack (often
  /// `Navigator.maybePop`) is called on the next frame, never while the pop
  /// would still be refused. If the page is still here afterwards (an onBack
  /// that does not pop), the guard is back for the next edit.
  void _releaseThenGoBack() {
    if (!_discarded) setState(() => _discarded = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onBack();
      setState(() => _discarded = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: widget.isDirty == null || _discarded,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Column(
        children: [
          SafeArea(
            bottom: false,
            child: TitleBar(
              title: widget.title,
              action: widget.actionLabel,
              onBack: _back,
              onAction: () => submitForm(widget.formKey, widget.onAction),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: AppForm(
              formKey: widget.formKey,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: PageContainer(
                  maxWidth: appFormMaxWidth,
                  child: _FormBody(
                    gap: AppSpacing.lg,
                    danger: widget.danger,
                    children: widget.children,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// [AppFormPage] in a dialog: a header, then a body that scrolls, so the
/// keyboard never overflows it. Put it directly in the dialog's builder.
class AppFormDialogBody extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback onBack;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;
  final Widget? danger;

  const AppFormDialogBody({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onAction,
    required this.onBack,
    required this.formKey,
    required this.children,
    this.danger,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TitleBar(
          title: title,
          action: actionLabel,
          onBack: onBack,
          onAction: () => submitForm(formKey, onAction),
        ),
        const Divider(height: 1),
        Flexible(
          child: AppForm(
            formKey: formKey,
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(AppSpacing.md),
              child: _FormBody(
                gap: AppSpacing.md,
                danger: danger,
                children: children,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A [Form] that shows no field error until the first save attempt, then
/// re-checks fields as the user types, so a fixed field clears its error.
/// Save through [submitForm] (or call [markFormAttempted] before `validate()`).
class AppForm extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final Widget child;

  const AppForm({super.key, required this.formKey, required this.child});

  @override
  State<AppForm> createState() => _AppFormState();
}

class _AppFormState extends State<AppForm> {
  bool _attempted = false;

  void _markAttempted() {
    if (!_attempted) setState(() => _attempted = true);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: widget.formKey,
      autovalidateMode: _attempted
          ? AutovalidateMode.onUserInteraction
          : AutovalidateMode.disabled,
      child: widget.child,
    );
  }
}

/// Tells the [AppForm] around [formKey] that a save was attempted. Does
/// nothing for a plain [Form].
void markFormAttempted(GlobalKey<FormState> formKey) {
  final context = formKey.currentContext;
  context?.findAncestorStateOfType<_AppFormState>()?._markAttempted();
}

/// Runs [onValid] only when the form behind [formKey] validates. The first
/// call marks the form as attempted, so errors then re-check as the user types.
void submitForm(GlobalKey<FormState> formKey, VoidCallback onValid) {
  markFormAttempted(formKey);
  if (formKey.currentState?.validate() ?? false) onValid();
}

class _FormBody extends StatelessWidget {
  final double gap;
  final List<Widget> children;
  final Widget? danger;

  const _FormBody({required this.gap, required this.children, this.danger});

  @override
  Widget build(BuildContext context) {
    final items = [...children, ?danger];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) SizedBox(height: gap),
          items[i],
        ],
      ],
    );
  }
}

Future<bool> _confirmDiscard(BuildContext context) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('ทิ้งการแก้ไข?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('แก้ไขต่อ'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('ทิ้ง'),
        ),
      ],
    ),
  );
  return discard ?? false;
}
