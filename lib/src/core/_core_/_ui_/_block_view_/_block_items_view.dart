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

  /// Wraps an item widget (or one or more cells on a table row) so it can be
  /// located, scrolled into view, and highlighted during client-side
  /// Type-Ahead search.
  @protected
  Widget buildFindableItemView(
    BuildContext context, {
    required Identifiable<Comparable> item,
    required Widget child,
  }) {
    return _ItemViewUtils.buildFindableItemView<Identifiable<Comparable>>(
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
