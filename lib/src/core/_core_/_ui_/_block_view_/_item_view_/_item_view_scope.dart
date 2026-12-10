part of '../../../core.dart';

/// Internal inherited scope exposing [_ItemViewRegistry] and the active
/// preview cursor ID to descendant item widgets inside [BlockItemsView].
class _ItemViewScope<ITEM extends Identifiable<Comparable>>
    extends InheritedWidget {
  final _ItemViewRegistry<ITEM> registry;
  final Comparable? highlightedDotItemId;
  final int indicatorPulseSeq;
  final TypeAheadSearchConfig typeAheadConfig;

  const _ItemViewScope({
    super.key,
    required this.registry,
    required this.highlightedDotItemId,
    required this.indicatorPulseSeq,
    required this.typeAheadConfig,
    required super.child,
  });

  /// Static lookup without registering a rebuild dependency.
  static _ItemViewScope<T>? of<T extends Identifiable<Comparable>>(
    BuildContext context,
  ) {
    return context.getInheritedWidgetOfExactType<_ItemViewScope<T>>();
  }

  /// Fallback lookup when the static type parameter [ITEM] is erased at runtime.
  static _ItemViewScope<Identifiable<Comparable>>? anyOf(
    BuildContext context,
  ) {
    final _ItemViewScope<Identifiable<Comparable>>? exact =
        context.getInheritedWidgetOfExactType<
            _ItemViewScope<Identifiable<Comparable>>>();
    if (exact != null) {
      return exact;
    }
    _ItemViewScope<Identifiable<Comparable>>? found;
    context.visitAncestorElements((Element ancestor) {
      if (ancestor.widget
          case final _ItemViewScope<Identifiable<Comparable>> scope) {
        found = scope;
        return false;
      }
      return true;
    });
    return found;
  }

  @override
  bool updateShouldNotify(covariant _ItemViewScope<ITEM> oldWidget) {
    return !identical(registry, oldWidget.registry) ||
        highlightedDotItemId != oldWidget.highlightedDotItemId ||
        indicatorPulseSeq != oldWidget.indicatorPulseSeq ||
        !identical(typeAheadConfig, oldWidget.typeAheadConfig);
  }
}
