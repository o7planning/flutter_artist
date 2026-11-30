part of '../__quick.dart';

/// Built-in default [FaLaunchpadUiBlueprint] used by FlutterArtist when no
/// custom Launchpad tile override is provided.
class FaDefaultLaunchpadUiBlueprint extends FaLaunchpadUiBlueprint {
  const FaDefaultLaunchpadUiBlueprint();

  @override
  Widget buildFolderTile(BuildContext context, {
    required AppCatalog catalog,
    required CatalogGroup group,
    required bool isSelected,
    required CatalogIconResolver iconResolver,
    required VoidCallback onActivate,
  }) {
    return GestureDetector(
      onTap: onActivate,
      child: _LaunchpadTile(
        catalog: catalog,
        node: CatalogGroupNode(group),
        isSelected: isSelected,
        iconResolver: iconResolver,
      ),
    );
  }

  @override
  Widget buildCommonTile(BuildContext context, {
    required AppCatalog catalog,
    required CatalogItem item,
    required bool isSelected,
    required bool isPinned,
    required CatalogIconResolver iconResolver,
    required VoidCallback onActivate,
    required VoidCallback onTogglePin,
  }) {
    return GestureDetector(
      onTap: onActivate,
      child: _LaunchpadTile(
        catalog: catalog,
        node: CatalogItemNode(item),
        isSelected: isSelected,
        iconResolver: iconResolver,
        onTogglePin: onTogglePin,
      ),
    );
  }
}
