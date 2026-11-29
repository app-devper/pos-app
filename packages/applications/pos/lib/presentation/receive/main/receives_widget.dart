// Flutter imports:
import 'package:design_system/theme/radius.dart';
import 'package:common/core/ext/date_ext.dart';
import 'package:flutter/material.dart';

// Package imports:
import 'package:design_system/widgets/error_state.dart';
import 'package:design_system/widgets/responsive.dart';

// Project imports:
import 'package:pos/container.dart';
import 'package:pos/domain/model/receive/receive.dart';
import 'package:pos/presentation/receive/main/receive_state.dart';
import 'package:pos/presentation/receive/main/receives_view_model.dart';
import 'package:design_system/theme/app_colors.dart';
import 'package:design_system/widgets/app_tag.dart';
import 'package:pos/presentation/core/list_empty_state.dart';
import 'package:pos/presentation/core/more_commands_button.dart';
import 'package:pos/localizations/language/languages.dart';

class ReceivesWidget extends StatefulWidget {
  final Function(Receive) onSelected;
  final Function() onMenu;

  /// Adds the first one, offered while the list is empty.
  final VoidCallback onAdd;

  const ReceivesWidget({
    super.key,
    required this.onSelected,
    required this.onMenu,
    required this.onAdd,
  });

  @override
  State<StatefulWidget> createState() => _ReceivesWidgetState();
}

class _ReceivesWidgetState extends State<ReceivesWidget> {
  final _searchEditingController = TextEditingController();
  final _searchNode = FocusNode();
  final _viewNode = FocusNode();

  late ReceivesViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = sl<ReceivesViewModel>();
    _viewModel.searchReceive('');
  }

  @override
  void dispose() {
    _searchEditingController.dispose();
    _searchNode.dispose();
    _viewNode.dispose();

    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _buildBody();
  }

  Column _buildBody() {
    final isMobile = Responsive.isMobile(context);
    return Column(
      children: <Widget>[
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(8),
                child: TextField(
                  focusNode: _searchNode,
                  controller: _searchEditingController,
                  decoration: InputDecoration(
                    contentPadding: const EdgeInsets.all(0),
                    hintText: 'ค้นหาเลขที่ใบรับสินค้า...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppRadius.card),
                      borderSide: BorderSide.none,
                    ),
                    fillColor: AppColors.of(context).border,
                    filled: true,
                    suffixIcon: IconButton(
                      tooltip: Languages.of(context).clearSearch,
                      splashRadius: 20,
                      onPressed: () {
                        FocusScope.of(context).requestFocus(_viewNode);
                        _searchEditingController.text = "";
                        _viewModel.searchReceive("");
                      },
                      icon: const Icon(Icons.clear),
                    ),
                  ),
                  onChanged: (value) {
                    _viewModel.searchReceive(value);
                  },
                  onSubmitted: (value) {},
                ),
              ),
            ),
            if (isMobile) ...[
              MoreCommandsButton(onPressed: () => widget.onMenu()),
              const SizedBox(width: 8),
            ]
          ],
        ),
        const Divider(height: 1),
        _buildProductList(),
      ],
    );
  }

  ValueListenableBuilder<ReceivesState> _buildProductList() {
    return ValueListenableBuilder<ReceivesState>(
      valueListenable: _viewModel.state,
      builder: (BuildContext context, ReceivesState state, _) {
        if (state.loading && state.items.isEmpty) {
          return Expanded(
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 6,
                color: Theme.of(context).colorScheme.primary,
                strokeCap: StrokeCap.round,
              ),
            ),
          );
        }
        if (state.error != null) {
          return Expanded(
            child: ErrorState(
                message: state.error!, onRetry: _viewModel.getReceives),
          );
        }
        if (state.items.isEmpty) {
          return Expanded(
            child: ListEmptyState(
              searched: _searchEditingController.text.isNotEmpty,
              icon: Icons.receipt_long_outlined,
              title: Languages.of(context).noReceivesYet,
              addLabel: Languages.of(context).addFirstReceive,
              onAdd: widget.onAdd,
            ),
          );
        }
        return _buildReceives(state.items);
      },
    );
  }

  /// Whether [receive] is still a draft or has been imported into stock.
  Widget _statusTag(Receive receive) {
    final strings = Languages.of(context);
    return receive.isImported
        ? AppTag(label: strings.receiptImported, tone: AppTagTone.success)
        : AppTag(label: strings.receiptDraft);
  }

  Expanded _buildReceives(List<Receive> item) {
    return Expanded(
      child: ListView.builder(
        itemCount: item.length,
        itemBuilder: (context, index) {
          final content = item[index];
          return Column(children: [
            ListTile(
              title: Text(content.code),
              subtitle: Text(
                "มูลค่า: ฿${content.totalCost.toStringAsFixed(2)}, วันที่: ${content.createdDate.formatDate()}",
                style: TextStyle(
                  color: AppColors.of(context).textSecondary,
                  fontSize: 14,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _statusTag(content),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: AppColors.of(context).textSecondary,
                  ),
                ],
              ),
              onTap: () {
                widget.onSelected(content);
              },
            ),
            const Divider(height: 1),
          ]);
        },
      ),
    );
  }
}
