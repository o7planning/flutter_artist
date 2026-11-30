part of '../__quick.dart';

/// Built-in default [FaWorkspaceSwitcherUiBlueprint] used by FlutterArtist when
/// no custom Workspace Switcher tile override is provided.
class FaDefaultWorkspaceSwitcherUiBlueprint
    extends FaWorkspaceSwitcherUiBlueprint {
  const FaDefaultWorkspaceSwitcherUiBlueprint();

  @override
  Widget buildFolderTile(
    BuildContext context, {
    required int pinnedCount,
    required bool isSelected,
    required VoidCallback onActivate,
  }) {
    return _PinnedFolderTile(
      count: pinnedCount,
      isSelected: isSelected,
      onTap: onActivate,
    );
  }

  @override
  Widget buildCommonTile(
    BuildContext context, {
    required CatalogItem item,
    required int index,
    required bool isSelected,
    required bool isPinned,
    required bool isCurrentScreen,
    required CatalogIconResolver iconResolver,
    required VoidCallback onActivate,
    required VoidCallback onTogglePin,
  }) {
    return _WorkspaceSwitcherTile(
      item: item,
      isSelected: isSelected,
      isCurrentScreen: isCurrentScreen,
      iconResolver: iconResolver,
      onTap: onActivate,
      onTogglePin: onTogglePin,
    );
  }
}
