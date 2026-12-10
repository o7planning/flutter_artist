part of '../../../core.dart';

/// Internal anchor widget registering [item]'s [BuildContext] into [registry]
/// and rendering a subtle top-right indicator dot when [item] is the active
/// preview/Type-Ahead candidate (avoiding border collisions with `currentItem`).
class _ItemViewAnchor<ITEM extends Identifiable<Comparable>>
    extends StatefulWidget {
  final ITEM item;
  final _ItemViewRegistry<ITEM> registry;
  final bool showIndicatorDot;
  final int pulseSeq;
  final TypeAheadSearchConfig typeAheadConfig;
  final Widget child;

  const _ItemViewAnchor({
    super.key,
    required this.item,
    required this.registry,
    required this.showIndicatorDot,
    required this.pulseSeq,
    required this.typeAheadConfig,
    required this.child,
  });

  @override
  State<_ItemViewAnchor<ITEM>> createState() => _ItemViewAnchorState<ITEM>();
}

class _ItemViewAnchorState<ITEM extends Identifiable<Comparable>>
    extends State<_ItemViewAnchor<ITEM>> {
  @override
  void initState() {
    super.initState();
    widget.registry.register(widget.item, context);
  }

  @override
  void didUpdateWidget(covariant _ItemViewAnchor<ITEM> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.registry, widget.registry) ||
        oldWidget.item.id != widget.item.id) {
      oldWidget.registry.unregister(oldWidget.item, context);
      widget.registry.register(widget.item, context);
    }
  }

  @override
  void dispose() {
    widget.registry.unregister(widget.item, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Comparable itemId = widget.item.id;
    if (!widget.showIndicatorDot ||
        _ActiveItemHighlightMarker.isHighlightedAbove(context, itemId)) {
      return widget.child;
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TypeAheadSearchConfig cfg = widget.typeAheadConfig;
    final Color effectiveDotColor = cfg.matchDotColor ?? colorScheme.primary;

    return _ActiveItemHighlightMarker(
      itemId: itemId,
      child: Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          widget.child,
          Positioned(
            top: cfg.matchDotTopOffset,
            right: cfg.matchDotRightOffset,
            child: IgnorePointer(
              child: _TypeAheadMatchDot(
                key: ValueKey<Comparable>(itemId),
                dotColor: effectiveDotColor,
                borderColor: colorScheme.surface,
                dotSize: cfg.matchDotSize,
                pulseCount: cfg.matchDotPulseCount,
                pulseSeq: widget.pulseSeq,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
