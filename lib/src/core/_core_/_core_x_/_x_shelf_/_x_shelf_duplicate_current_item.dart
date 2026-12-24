part of '../../core.dart';

class _XShelfDuplicateCurrentItem extends XShelf {
  _XShelfDuplicateCurrentItem({
    required Block block,
  }) : super(
          xShelfType: XShelfType.blockDuplicateCurrentItem,
          shelf: block.shelf,
        );
}
