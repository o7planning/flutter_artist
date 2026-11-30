part of '../__quick.dart';

/// Represents a single rectangular action tile inside [QuickLauncherDialog].
class QuickLauncherItem {
  /// Icon displayed on the left side of the rectangular tile.
  final IconData icon;

  /// Short label displayed next to the icon.
  final String label;

  /// Optional full description shown on hover tooltip and keyboard highlight.
  final String? tooltip;

  /// Optional custom accent color for the icon when idle.
  final Color? iconColor;

  /// Callback invoked immediately after the launcher dialog closes.
  final VoidCallback onSelected;

  const QuickLauncherItem({
    required this.icon,
    required this.label,
    required this.onSelected,
    this.tooltip,
    this.iconColor,
  });
}
