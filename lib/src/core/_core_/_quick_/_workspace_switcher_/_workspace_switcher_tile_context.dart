part of '../__quick.dart';

/// Context metadata passed to a custom [WorkspaceSwitcherTileBuilder].
class WorkspaceSwitcherTileContext {
  final CatalogItem item;
  final int index;
  final bool isSelected;
  final bool isPinned;
  final bool isCurrentScreen;
  final CatalogIconResolver iconResolver;
  final VoidCallback onActivate;
  final VoidCallback onTogglePin;

  const WorkspaceSwitcherTileContext({
    required this.item,
    required this.index,
    required this.isSelected,
    required this.isPinned,
    required this.isCurrentScreen,
    required this.iconResolver,
    required this.onActivate,
    required this.onTogglePin,
  });
}
