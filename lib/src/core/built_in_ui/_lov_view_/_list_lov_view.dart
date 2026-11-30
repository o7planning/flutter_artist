part of '../_built_in_ui.dart';

/// Base scrollable list [LovView] that automatically manages:
/// - Keyboard cursor highlight rendering ([LovModel.highlightedItem])
/// - Automatic viewport scrolling to keep the highlighted item visible
/// - Single/multi-selection toggling and double-tap confirmation
/// - Loading and empty states
///
/// Extend [ListLovView] and override [buildItemContent] to build rich custom
/// item layouts without manually wiring `ScrollController` or item keys.
abstract class ListLovView<ITEM extends Identifiable<Comparable>>
    extends LovView<LovModel<Comparable, ITEM, FilterCriteria>> {
  final EdgeInsetsGeometry? listPadding;
  final EdgeInsetsGeometry itemPadding;
  final bool showDivider;
  final bool showBorder;
  final bool showSelectionCheckbox;
  final String emptyText;

  /// Optional callback invoked when an item is double-tapped.
  /// When omitted, double-tapping an item in [LovSelectionMode.single]
  /// automatically selects the item and confirms the enclosing dialog.
  final void Function(BuildContext context, ITEM item)? onItemDoubleTap;

  const ListLovView({
    super.key,
    required super.lovModel,
    this.listPadding,
    this.itemPadding = const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    this.showDivider = true,
    this.showBorder = true,
    this.showSelectionCheckbox = true,
    this.emptyText = 'No items found.',
    this.onItemDoubleTap,
    super.onConfirm,
    super.config,
  });

  bool get _isMulti => lovModel.selectionMode == LovSelectionMode.multiple;

  /// Builds the inner visual content for a single [item] row.
  @protected
  Widget buildItemContent(BuildContext context,
      ITEM item,
      bool selected,
      bool highlighted,);

  @override
  Widget buildContent(BuildContext context) {
    final Widget body = Column(
      children: [
        if (lovModel.isQuerying && lovModel.isNotEmpty)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: _buildBody(context),
        ),
      ],
    );

    if (!showBorder) {
      return body;
    }

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: context.faColors.divider.subtle),
        borderRadius: BorderRadius.circular(4),
      ),
      child: body,
    );
  }

  Widget _buildBody(BuildContext context) {
    final List<ITEM> items = lovModel.items;

    if (items.isEmpty) {
      if (lovModel.isQuerying) {
        // IMPORTANT: No need CircularProgressIndicator (Use Indicator of Overlay).
        return const SizedBox();
      }
      return Center(
        child: Text(
          emptyText,
          style: TextStyle(color: context.faColors.ink.secondary),
        ),
      );
    }

    if (showDivider) {
      return ListView.separated(
        controller: scrollControllerOf(context),
        padding: listPadding,
        itemCount: items.length,
        separatorBuilder: (_, __) =>
            Divider(
              height: 1,
              thickness: 0.5,
              color: context.faColors.divider.subtle,
            ),
        itemBuilder: (BuildContext context, int index) {
          return _buildRow(context, items[index]);
        },
      );
    }

    return ListView.builder(
      controller: scrollControllerOf(context),
      padding: listPadding,
      itemCount: items.length,
      itemBuilder: (BuildContext context, int index) {
        return _buildRow(context, items[index]);
      },
    );
  }

  Widget _buildRow(BuildContext context, ITEM item) {
    final bool selected = lovModel.isSelectedItem(item);
    final bool highlighted = lovModel.isHighlightedItem(item);

    final Color rowColor = selected
        ? context.faColors.surface.item.selected
        : highlighted
        ? context.faColors.surface.item.selected.withValues(alpha: 0.45)
        : context.faColors.surface.item;

    return Material(
      key: keyForItem(context, item),
      color: rowColor,
      child: InkWell(
        onTap: () {
          lovModel.setHighlightedItem(item, refresh: false);
          if (_isMulti) {
            lovModel.toggleSelectItem(item);
          } else {
            lovModel.setSelectedItem(item, selected: true);
          }
        },
        onDoubleTap: () {
          lovModel.setHighlightedItem(item, refresh: false);
          if (!_isMulti) {
            lovModel.setSelectedItem(item, selected: true);
          }
          if (onItemDoubleTap != null) {
            onItemDoubleTap!(context, item);
          } else if (!_isMulti) {
            confirmDialog(context);
          }
        },
        child: Container(
          padding: itemPadding,
          decoration: BoxDecoration(
            border: resolveItemBorder(context, item),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_isMulti && showSelectionCheckbox) ...[
                Checkbox(
                  value: selected,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: (bool? checked) {
                    lovModel.setHighlightedItem(item, refresh: false);
                    lovModel.setSelectedItem(item, selected: checked == true);
                  },
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: buildItemContent(context, item, selected, highlighted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
