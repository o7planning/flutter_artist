part of '../../core.dart';

/// Internal dialog return wrapper distinguishing "confirmed (possibly empty)"
/// from "cancelled" (`null` returned by `showDialog`).
class _LovDialogResult<ITEM extends Identifiable<Comparable>> {
  final List<ITEM> selectedItems;

  const _LovDialogResult({required this.selectedItems});
}

/// Inherited scope exposing dialog-level confirmation and cancellation callbacks
/// to descendant views such as [LovView] and [LovSelectedItemsBar].
class _LovDialogScope extends InheritedWidget {
  final VoidCallback onConfirm;
  final VoidCallback onCancel;

  const _LovDialogScope({
    required this.onConfirm,
    required this.onCancel,
    required super.child,
  });

  static _LovDialogScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_LovDialogScope>();
  }

  @override
  bool updateShouldNotify(covariant _LovDialogScope oldWidget) {
    return onConfirm != oldWidget.onConfirm || onCancel != oldWidget.onCancel;
  }
}

/// Internal modal dialog hosting an optional [FilterPanel], the primary [LovView],
/// an optional pagination bar, a [LovSelectedItemsBar], and confirmation actions
/// inside a [FaDialog].
class _LovPickerDialog<ITEM extends Identifiable<Comparable>>
    extends StatelessWidget {
  final LovModel lovModel;
  final FilterPanel? filterPanel;
  final LovView lovView;
  final Widget? pagination;
  final LovFieldStyle style;
  final String Function(ITEM item)? itemToString;

  const _LovPickerDialog({
    required this.lovModel,
    required this.filterPanel,
    required this.lovView,
    required this.pagination,
    required this.style,
    this.itemToString,
  });

  static Future<_LovDialogResult<ITEM>?>
  show<ITEM extends Identifiable<Comparable>>({
    required BuildContext context,
    required LovModel lovModel,
    required FilterPanel? filterPanel,
    required LovView lovView,
    required Widget? pagination,
    required LovFieldStyle style,
    String Function(ITEM item)? itemToString,
  }) async {
    return await showDialog<_LovDialogResult<ITEM>>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        return _LovPickerDialog<ITEM>(
          lovModel: lovModel,
          filterPanel: filterPanel,
          lovView: lovView,
          pagination: pagination,
          style: style,
          itemToString: itemToString,
        );
      },
    );
  }

  void _onConfirm(BuildContext context) {
    final List<ITEM> picked = lovModel.selectedItems.cast<ITEM>().toList();
    Navigator.of(context).pop(_LovDialogResult<ITEM>(selectedItems: picked));
  }

  void _onCancel(BuildContext context) {
    Navigator.of(context).pop(null);
  }

  @override
  Widget build(BuildContext context) {
    final String effectiveTitle = style.dialogTitle ??
        style.labelText ??
        lovModel.description ??
        lovModel.name;

    void confirm() => _onConfirm(context);
    void cancel() => _onCancel(context);

    return _LovDialogScope(
      onConfirm: confirm,
      onCancel: cancel,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.escape): cancel,
          MnemonicModifier.primary.toActivator(LogicalKeyboardKey.enter):
          confirm,
        },
        child: FaDialog(
          titleText: effectiveTitle,
          contentPadding: style.dialogContentPadding,
          preferredContentWidth: style.dialogWidth,
          preferredContentHeight: style.dialogHeight,
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (filterPanel != null) ...[
                filterPanel!,
                const SizedBox(height: 8),
              ],
              Expanded(
                child: lovView,
              ),
              if (pagination != null) ...[
                const SizedBox(height: 6),
                pagination!,
              ],
              const SizedBox(height: 6),
              LovSelectedItemsBar<ITEM>(
                ownerClassInstance: this,
                lovModel: lovModel,
                itemToString: itemToString,
              ),
              const Divider(height: 16),
              _buildFooterActions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooterActions(BuildContext context) {
    final bool isMulti = lovModel.selectionMode == LovSelectionMode.multiple;

    return Row(
      children: [
        if (isMulti)
          TextButton(
            onPressed: () => lovModel.clearSelection(),
            child: Text(style.clearSelectionButtonText),
          ),
        const Spacer(),
        TextButton(
          onPressed: () => _onCancel(context),
          child: Text(style.cancelButtonText),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: () => _onConfirm(context),
          child: Text(style.confirmButtonText),
        ),
      ],
    );
  }
}
