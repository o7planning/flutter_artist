part of '../../core.dart';

/// Abstract base widget for rendering the selectable item list, grid, or table
/// of a [LovModel] (typically hosted inside a [FormBuilderLovField] dialog).
///
/// Subclasses override [buildContent] and can use the built-in helpers
/// ([scrollControllerOf], [keyForItem], [buildItemTile],
/// [resolveItemBackgroundColor], [resolveItemBorder]) to automatically support
/// keyboard highlight rendering, auto-scrolling, and dialog confirmation.
abstract class LovView<
LOV_MODEL extends LovModel<
    Comparable, //
    Identifiable<Comparable>,
    FilterCriteria>> extends StatelessWidget {
  final LOV_MODEL lovModel;
  final LovViewConfig config;

  /// Optional confirmation callback when pressing `Enter` inside this view.
  /// Automatically uses the enclosing dialog's confirm action when omitted.
  final VoidCallback? onConfirm;

  const LovView({
    required this.lovModel,
    LovViewConfig? config,
    this.onConfirm,
    super.key,
  }) : config = config ?? const LovViewConfig();

  /// Returns the managed [ScrollController] that automatically scrolls to keep
  /// [LovModel.highlightedItem] visible during keyboard navigation.
  ///
  /// Attach this controller to your `ListView`, `GridView`, or `SingleChildScrollView`.
  @protected
  ScrollController? scrollControllerOf(BuildContext context) {
    return _LovViewRenderScope
        .maybeOf(context)
        ?.scrollController;
  }

  /// Returns a tracked [Key] for [item] so [LovViewBuilder] can scroll it into
  /// view automatically when highlighted via keyboard navigation.
  @protected
  Key? keyForItem(BuildContext context, Identifiable<Comparable> item) {
    return _LovViewRenderScope.maybeOf(context)?.keyForItem(item);
  }

  /// Triggers confirmation of the enclosing LOV dialog (if any).
  @protected
  void confirmDialog(BuildContext context) {
    final VoidCallback? callback =
        onConfirm ?? _LovDialogScope
            .maybeOf(context)
            ?.onConfirm;
    callback?.call();
  }

  /// Resolves the background color for [item] based on whether it is
  /// currently selected and/or highlighted by keyboard navigation.
  @protected
  Color? resolveItemBackgroundColor(BuildContext context,
      Identifiable<Comparable> item,) {
    final bool isSelected = lovModel.isSelectedItem(item);
    final bool isHighlighted = lovModel.isHighlightedItem(item);
    if (!isSelected && !isHighlighted) {
      return null;
    }

    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;
    if (isSelected && isHighlighted) {
      return colorScheme.primaryContainer.withValues(alpha: 0.72);
    }
    if (isSelected) {
      return colorScheme.primaryContainer.withValues(alpha: 0.42);
    }
    return colorScheme.secondaryContainer.withValues(alpha: 0.55);
  }

  /// Resolves a subtle focus indicator border when [item] is highlighted,
  /// keeping the cursor position clear even across already-selected items.
  @protected
  BoxBorder? resolveItemBorder(BuildContext context,
      Identifiable<Comparable> item,) {
    if (!lovModel.isHighlightedItem(item)) {
      return null;
    }
    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;
    return Border(
      left: BorderSide(
        color: colorScheme.primary,
        width: 3.0,
      ),
    );
  }

  /// Convenience item wrapper that attaches [keyForItem], applies highlight and
  /// selection styling, updates [LovModel.highlightedItem] on tap, toggles
  /// selection, and confirms on double-tap in [LovSelectionMode.single].
  @protected
  Widget buildItemTile(BuildContext context, {
    required Identifiable<Comparable> item,
    required Widget child,
    EdgeInsetsGeometry? padding,
    BorderRadius? borderRadius,
    VoidCallback? onTap,
    VoidCallback? onDoubleTap,
  }) {
    return InkWell(
      key: keyForItem(context, item),
      borderRadius: borderRadius,
      onTap: onTap ??
              () {
            lovModel.setHighlightedItem(item, refresh: false);
            lovModel.toggleSelectItem(item);
          },
      onDoubleTap: onDoubleTap ??
              () {
            lovModel.setHighlightedItem(item, refresh: false);
            if (lovModel.selectionMode == LovSelectionMode.single) {
              lovModel.setSelectedItem(item, selected: true);
              confirmDialog(context);
            } else {
              lovModel.toggleSelectItem(item);
            }
          },
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: resolveItemBackgroundColor(context, item),
          border: resolveItemBorder(context, item),
          borderRadius: borderRadius,
        ),
        child:
        padding != null ? Padding(padding: padding, child: child) : child,
      ),
    );
  }

  @override
  @nonVirtual
  Widget build(BuildContext context) {
    return LovViewBuilder(
      ownerClassInstance: this,
      description: '',
      lovModel: lovModel,
      onConfirm: onConfirm,
      config: config,
      build: () {
        return buildContent(context);
      },
    );
  }

  Widget buildContent(BuildContext context);
}
