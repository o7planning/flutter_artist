part of '../__quick.dart';

/// UI tile builder blueprint for Workspace Switcher (F3).
abstract class FaWorkspaceSwitcherUiBlueprint {
  const FaWorkspaceSwitcherUiBlueprint();

  /// Builds a custom folder tile for the Pinned group, or `null` to use the
  /// default Pinned folder tile.
  Widget? buildFolderTile(BuildContext context, {
    required int pinnedCount,
    required bool isSelected,
    required VoidCallback onActivate,
  }) =>
      null;

  /// Builds a custom item tile for a pinned or recent [CatalogItem], or `null`
  /// to use the default workspace switcher tile.
  Widget? buildCommonTile(BuildContext context, {
    required CatalogItem item,
    required int index,
    required bool isSelected,
    required bool isPinned,
    required bool isCurrentScreen,
    required CatalogIconResolver iconResolver,
    required VoidCallback onActivate,
    required VoidCallback onTogglePin,
  }) =>
      null;
}
