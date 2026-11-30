part of '../__quick.dart';


/// UI tile builder blueprint for Quick Launcher (F1).
abstract class FaQuickLauncherUiBlueprint {
  const FaQuickLauncherUiBlueprint();

  /// Builds a custom item tile for a [QuickLauncherItem], or `null` to use the
  /// default quick launcher tile.
  Widget? buildCommonTile(BuildContext context, {
    required int index,
    required QuickLauncherItem item,
    required double width,
    required double height,
    required bool isCompact,
    required bool isHighlighted,
    required VoidCallback onHover,
    required VoidCallback onTap,
  }) =>
      null;
}
