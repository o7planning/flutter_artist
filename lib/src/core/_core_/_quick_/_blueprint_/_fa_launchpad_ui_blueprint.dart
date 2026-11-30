part of '../__quick.dart';

/// UI tile builder blueprint for Launchpad (F2).
abstract class FaLaunchpadUiBlueprint {
  const FaLaunchpadUiBlueprint();

  /// Builds a custom folder tile for a [CatalogGroup], or `null` to use the
  /// default folder tile.
  Widget? buildFolderTile(BuildContext context, {
    required AppCatalog catalog,
    required CatalogGroup group,
    required bool isSelected,
    required CatalogIconResolver iconResolver,
    required VoidCallback onActivate,
  }) =>
      null;

  /// Builds a custom item tile for a [CatalogItem], or `null` to use the
  /// default item tile.
  Widget? buildCommonTile(BuildContext context, {
    required AppCatalog catalog,
    required CatalogItem item,
    required bool isSelected,
    required bool isPinned,
    required CatalogIconResolver iconResolver,
    required VoidCallback onActivate,
    required VoidCallback onTogglePin,
  }) =>
      null;
}
