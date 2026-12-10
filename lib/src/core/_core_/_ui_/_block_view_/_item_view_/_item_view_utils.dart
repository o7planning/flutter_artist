part of '../../../core.dart';

/// Internal utility backing [BlockItemsView.buildFindableItemContent] and
/// [BlockItemsViewBuilder.buildFindableItemContent].
class _ItemViewUtils {
  const _ItemViewUtils._();

  static Widget buildFindableItemContent<ITEM extends Identifiable<Comparable>>(
    BuildContext context, {
    required ITEM item,
    required Widget child,
  }) {
    final _ItemViewScope<Identifiable<Comparable>>? scope =
        _ItemViewScope.anyOf(context);
    if (scope == null) {
      return child;
    }
    final bool showDot = scope.highlightedDotItemId == item.id;
    return _ItemViewAnchor<Identifiable<Comparable>>(
      item: item,
      registry: scope.registry,
      showIndicatorDot: showDot,
      pulseSeq: scope.indicatorPulseSeq,
      typeAheadConfig: scope.typeAheadConfig,
      child: child,
    );
  }
}
