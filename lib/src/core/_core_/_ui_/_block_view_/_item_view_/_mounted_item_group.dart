part of '../../../core.dart';

class _MountedItemGroup<ITEM extends Identifiable<Comparable>> {
  ITEM item;
  final Set<BuildContext> contexts = <BuildContext>{};

  _MountedItemGroup({required this.item});
}