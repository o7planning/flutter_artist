part of '../_built_in_ui.dart';

/// Built-in, zero-dependency list [LovView] supporting leading/trailing widgets,
/// primary title, and optional secondary subtitle.
///
/// Supports two usage styles:
/// 1. **Inline**: Pass [titleGetter] / [subtitleGetter] (or widget builders)
///    directly into the constructor. Falls back to `item.toString()` if omitted.
/// 2. **Reusable subclass**: Extend [DefaultListLovView] and override
///    [getTitle], [getSubtitle], or [buildItemContent].
class DefaultListLovView<ITEM extends Identifiable<Comparable>>
    extends ListLovView<ITEM> {
  final String Function(ITEM item)? titleGetter;
  final String? Function(ITEM item)? subtitleGetter;

  final Widget Function(
    BuildContext context,
    ITEM item,
    bool selected,
    bool highlighted,
  )? titleBuilder;

  final Widget? Function(
    BuildContext context,
    ITEM item,
    bool selected,
    bool highlighted,
  )? subtitleBuilder;

  final Widget? Function(
    BuildContext context,
    ITEM item,
    bool selected,
    bool highlighted,
  )? leadingBuilder;

  final Widget? Function(
    BuildContext context,
    ITEM item,
    bool selected,
    bool highlighted,
  )? trailingBuilder;

  final TextStyle? titleStyle;
  final TextStyle? subtitleStyle;
  final double subtitleSpacing;

  const DefaultListLovView({
    super.key,
    required super.lovModel,
    this.titleGetter,
    this.subtitleGetter,
    this.titleBuilder,
    this.subtitleBuilder,
    this.leadingBuilder,
    this.trailingBuilder,
    this.titleStyle,
    this.subtitleStyle,
    this.subtitleSpacing = 2,
    super.listPadding,
    super.itemPadding,
    super.showDivider,
    super.showBorder,
    super.showSelectionCheckbox,
    super.emptyText,
    super.onItemDoubleTap,
    super.onConfirm,
    super.config,
  });

  /// Resolves the primary text label for [item] when [titleBuilder] is omitted.
  @protected
  String getTitle(ITEM item) {
    return titleGetter != null ? titleGetter!(item) : item.toString();
  }

  /// Resolves the optional secondary text label for [item] when [subtitleBuilder] is omitted.
  @protected
  String? getSubtitle(ITEM item) {
    return subtitleGetter?.call(item);
  }

  @override
  Widget buildItemContent(
    BuildContext context,
    ITEM item,
    bool selected,
    bool highlighted,
  ) {
    final Widget? leading =
        leadingBuilder?.call(context, item, selected, highlighted);
    final Widget? trailing =
        trailingBuilder?.call(context, item, selected, highlighted);

    final Widget titleWidget = titleBuilder != null
        ? titleBuilder!(context, item, selected, highlighted)
        : Text(
            getTitle(item),
            style: titleStyle ??
                TextStyle(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          );

    Widget? subtitleWidget;
    if (subtitleBuilder != null) {
      subtitleWidget = subtitleBuilder!(context, item, selected, highlighted);
    } else {
      final String? subtitleText = getSubtitle(item);
      if (subtitleText != null && subtitleText.isNotEmpty) {
        subtitleWidget = Text(
          subtitleText,
          style: subtitleStyle ??
              TextStyle(
                fontSize: 12,
                color: context.faColors.ink.secondary,
              ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        );
      }
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (leading != null) ...[
          leading,
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              titleWidget,
              if (subtitleWidget != null) ...[
                SizedBox(height: subtitleSpacing),
                subtitleWidget,
              ],
            ],
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          trailing,
        ],
      ],
    );
  }
}
