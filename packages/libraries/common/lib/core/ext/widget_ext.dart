// Flutter imports:
import 'package:flutter/material.dart';

// Project imports:
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/theme/color.dart';
import 'package:design_system/widgets/app_form.dart';
import 'package:design_system/widgets/error_state.dart';
import 'package:common/localizations/localizations.dart';
import 'package:common/core/error/failure.dart';
import 'package:common/widgets/loading_dialog.dart';

// Package imports:

void showLoadingDialog(BuildContext context) {
  showDialog(
    barrierDismissible: false,
    context: context,
    builder: (BuildContext context) => const LoadingDialog(),
  );
}

void hideLoadingDialog(BuildContext context) {
  Navigator.pop(context);
}

void showAlertDialog(
  BuildContext context,
  String message,
  VoidCallback onConfirm,
) {
  final localizations = CommonLocalizations.of(context);
  AlertDialog alert = AlertDialog(
    title: Text(
      localizations.errorTitle,
      style: TextStyle(
        color: AppColors.of(context).textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    ),
    titlePadding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 0.0),
    content: Text(
      message,
      style: TextStyle(
        color: AppColors.of(context).textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.normal,
      ),
    ),
    contentPadding: const EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 0.0),
    actions: [
      TextButton(
        child: Text(
          localizations.okBtn,
          style: TextStyle(
            color: AppColors.of(context).textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        onPressed: () {
          Navigator.pop(context);
          onConfirm.call();
        },
      ),
    ],
  );
  // Show the dialog
  showDialog(
    barrierDismissible: false,
    context: context,
    builder: (BuildContext context) {
      return PopScope(
        canPop: false,
        child: alert,
      );
    },
  );
}

void showConfirmDialog(
  BuildContext context,
  String message,
  VoidCallback onConfirm,
) {
  final localizations = CommonLocalizations.of(context);
  AlertDialog alert = AlertDialog(
    title: Text(
      localizations.warningTitle,
      style: TextStyle(
        color: AppColors.of(context).textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.bold,
      ),
    ),
    titlePadding: const EdgeInsets.fromLTRB(24.0, 20.0, 24.0, 0.0),
    content: Text(
      message,
      style: TextStyle(
        fontFamily: "Sarabun",
        color: AppColors.of(context).textPrimary,
        fontSize: 16,
        fontWeight: FontWeight.normal,
      ),
    ),
    contentPadding: EdgeInsets.fromLTRB(24.0, 8.0, 24.0, 0.0),
    actions: [
      TextButton(
        child: Text(
          localizations.cancelBtn,
          style: TextStyle(
            color: AppColors.of(context).textSecondary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        onPressed: () {
          Navigator.pop(context);
        },
      ),
      TextButton(
        child: Text(
          localizations.confirmBtn,
          style: TextStyle(
            color: AppColors.of(context).textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        onPressed: () {
          Navigator.pop(context);
          onConfirm.call();
        },
      ),
    ],
  );
  // Show the dialog
  showDialog(
    barrierDismissible: false,
    context: context,
    builder: (BuildContext context) {
      return PopScope(
        canPop: false,
        child: alert,
      );
    },
  );
}

void fieldFocusChange(
  BuildContext context,
  FocusNode currentFocus,
  FocusNode nextFocus,
) {
  currentFocus.unfocus();
  FocusScope.of(context).requestFocus(nextFocus);
}

Widget buildTextFormField(
  BuildContext context,
  FocusNode focusNode,
  TextEditingController controller,
  String labelText,
  TextInputType textInputType,
  FocusNode nextNode,
) {
  final Size size = MediaQuery.of(context).size;
  return SizedBox(
    width: size.width,
    child: TextFormField(
      focusNode: focusNode,
      controller: controller,
      keyboardType: textInputType,
      decoration: appFieldDecoration(context, label: labelText),
      cursorColor: AppColors.of(context).textHint,
      onFieldSubmitted: (term) {
        fieldFocusChange(context, focusNode, nextNode);
      },
    ),
  );
}

Widget buildAddressFormField(
  BuildContext context,
  FocusNode focusNode,
  TextEditingController controller,
  String labelText,
  TextInputType textInputType,
  FocusNode nextNode,
) {
  final Size size = MediaQuery.of(context).size;
  return SizedBox(
    width: size.width,
    child: TextFormField(
      minLines: 2,
      maxLines: 2,
      focusNode: focusNode,
      controller: controller,
      keyboardType: textInputType,
      textAlignVertical: TextAlignVertical.top,
      decoration: appFieldDecoration(context, label: labelText),
      cursorColor: AppColors.of(context).textHint,
      onFieldSubmitted: (term) {
        fieldFocusChange(context, focusNode, nextNode);
      },
    ),
  );
}

Widget buildTextFormFieldReadOnly(
  BuildContext context,
  FocusNode focusNode,
  TextEditingController controller,
  String labelText,
  TextInputType textInputType,
  FocusNode nextNode,
) {
  final Size size = MediaQuery.of(context).size;
  return SizedBox(
    width: size.width,
    child: TextFormField(
      focusNode: focusNode,
      controller: controller,
      keyboardType: textInputType,
      readOnly: true,
      decoration: appFieldDecoration(context, label: labelText),
      cursorColor: AppColors.of(context).textHint,
      onFieldSubmitted: (term) {
        fieldFocusChange(context, focusNode, nextNode);
      },
    ),
  );
}

extension WidgetStream<T> on Stream<T> {
  StreamBuilder<T> toWidget(
      {required T initialData,
      required Widget Function(T event) widgetBuilder}) {
    return StreamBuilder(
      initialData: initialData,
      stream: this,
      builder: (BuildContext context, AsyncSnapshot<T> snapshot) {
        return widgetBuilder(snapshot.requireData);
      },
    );
  }
}

extension WidgetFutureLoading<T> on Future<T> {
  /// [onRetry] should re-create the future the caller passed in; without it the
  /// failure is still reported, just without a way to try again.
  FutureBuilder<T> toWidgetLoading({
    required Widget Function(T event) widgetBuilder,
    VoidCallback? onRetry,
  }) {
    return FutureBuilder(
      future: this,
      builder: (BuildContext context, AsyncSnapshot<T> snapshot) {
        if (snapshot.hasError) {
          // An empty container here left the user staring at a blank screen
          // with no way to tell a failed load from an empty list.
          return ErrorState(
            message: toFailure(snapshot.error!).getMessage(),
            onRetry: onRetry,
          );
        } else if (snapshot.hasData) {
          return widgetBuilder(snapshot.requireData);
        } else {
          return const Center(
            child: CircularProgressIndicator(
              color: CustomColor.primary,
              strokeWidth: 6,
              strokeCap: StrokeCap.round,
            ),
          );
        }
      },
    );
  }
}

extension WidgetErrorLoading<T> on Future<T> {
  FutureBuilder<T> toWidgetErrorLoading(
      {required Widget Function() widgetBuilder}) {
    return FutureBuilder(
      future: this,
      builder: (BuildContext context, AsyncSnapshot<T> snapshot) {
        if (snapshot.hasError) {
          return widgetBuilder();
        } else if (snapshot.hasData) {
          return Container();
        } else {
          return const Center(
            child: CircularProgressIndicator(
              strokeWidth: 6,
              color: CustomColor.primary,
              strokeCap: StrokeCap.round,
            ),
          );
        }
      },
    );
  }
}
