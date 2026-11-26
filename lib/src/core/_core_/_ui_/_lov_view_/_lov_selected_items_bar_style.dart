part of '../../core.dart';

/// Visual styling options for [LovSelectedItemsBar].
class LovSelectedItemsBarStyle {
  final double height;
  final EdgeInsets padding;
  final double chipSpacing;
  final String emptyText;
  final String clearAllTooltip;
  final Decoration? decoration;

  const LovSelectedItemsBarStyle({
    this.height = 40,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    this.chipSpacing = 6,
    this.emptyText = 'No items selected',
    this.clearAllTooltip = 'Clear all selections',
    this.decoration,
  });
}
