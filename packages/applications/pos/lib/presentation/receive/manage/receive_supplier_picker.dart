// Flutter imports:
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/theme/spacing.dart';
import 'package:design_system/widgets/buttons.dart';
import 'package:design_system/widgets/dropdown_input.dart';

// Project imports:
import 'package:pos/domain/model/supplier/supplier.dart';

/// The height of a single-line form field.
const double _fieldHeight = 56;

/// The receipt's supplier: a labelled dropdown and a button that adds one.
class ReceiveSupplierPicker extends StatelessWidget {
  final List<Supplier> suppliers;
  final Supplier? value;
  final ValueChanged<Supplier?> onChanged;
  final VoidCallback onAdd;

  /// The add button's name.
  final String addLabel;

  const ReceiveSupplierPicker({
    super.key,
    required this.suppliers,
    required this.value,
    required this.onChanged,
    required this.onAdd,
    required this.addLabel,
  });

  @override
  Widget build(BuildContext context) {
    // The button sits beside the field itself, not beside its error text.
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Flexible(
          child: DropdownInput<Supplier>(
            hintText: "ร้านขายสินค้า",
            options: suppliers,
            value: value,
            onChanged: onChanged,
            getLabel: (Supplier value) => value.name,
            validator: (Supplier? chosen) =>
                chosen == null ? 'กรุณาเลือกร้านขายสินค้า' : null,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 60,
          height: _fieldHeight,
          child: ButtonIconWidget(
            key: const Key("supplier"),
            onClicked: onAdd,
            tooltip: addLabel,
            icon: const Icon(Icons.add_business),
          ),
        ),
      ],
    );
  }
}
