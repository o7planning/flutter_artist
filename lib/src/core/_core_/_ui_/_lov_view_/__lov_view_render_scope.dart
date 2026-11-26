part of '../../core.dart';


/// Internal inherited scope providing a shared [ScrollController] and per-item
/// [GlobalKey] registry so [LovViewBuilder] can automatically scroll any
/// [LovView] implementation (`ListView`, `GridView`, `Table`, etc.) to keep
/// [LovModel.highlightedItem] visible during keyboard navigation.
class _LovViewRenderScope extends InheritedWidget {
  final ScrollController scrollController;
  final GlobalKey Function(Identifiable<Comparable> item) keyForItem;

  const _LovViewRenderScope({
    required this.scrollController,
    required this.keyForItem,
    required super.child,
  });

  static _LovViewRenderScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<_LovViewRenderScope>();
  }

  @override
  bool updateShouldNotify(covariant _LovViewRenderScope oldWidget) {
    return scrollController != oldWidget.scrollController;
  }
}