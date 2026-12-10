part of '../../core.dart';

abstract class BlockItemsView<
    BLOCK extends Block<
        Comparable, //
        Identifiable<Comparable>,
        Identifiable<Comparable>,
        FilterCriteria>> extends StatelessWidget {
  final BLOCK block;
  final BlockItemsViewConfig config;

  const BlockItemsView({
    required this.block,
    required BlockItemsViewConfig? config,
    super.key,
  }) : config = config ?? const BlockItemsViewConfig();

  /// Wraps the findable content of an item (such as a card, list tile, or
  /// primary table cell) so it can be located, scrolled into view, and
  /// highlighted with a top-right indicator dot during keyboard preview
  /// navigation and client-side Type-Ahead search.
  @protected
  Widget buildFindableItemContent(
    BuildContext context, {
    required Identifiable<Comparable> item,
    required Widget child,
  }) {
    return _ItemViewUtils.buildFindableItemContent<Identifiable<Comparable>>(
      context,
      item: item,
      child: child,
    );
  }

  @override
  @nonVirtual
  Widget build(BuildContext context) {
    return BlockItemsViewBuilder(
      ownerClassInstance: this,
      description: '',
      block: block,
      config: config,
      build: (BuildContext innerContext) {
        return buildContent(innerContext);
      },
    );
  }

  Widget buildContent(BuildContext context);
}
