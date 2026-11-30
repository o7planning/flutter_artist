part of '../__quick.dart';

sealed class _SwitcherSlot {
  const _SwitcherSlot();
}

final class _PinnedFolderSlot extends _SwitcherSlot {
  final int pinnedCount;

  const _PinnedFolderSlot({required this.pinnedCount});
}

final class _CatalogItemSlot extends _SwitcherSlot {
  final CatalogItem item;

  const _CatalogItemSlot({required this.item});
}

enum _SelectionMode {
  initialSmart,
  preserveCurrent,
  enterFolder,
  exitFolder,
}
