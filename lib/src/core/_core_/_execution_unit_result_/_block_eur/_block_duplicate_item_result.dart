part of '../../core.dart';

class BlockDuplicateItemResult<
ID extends Comparable, //
ITEM extends Identifiable<ID>,
ITEM_DETAIL extends Identifiable<ID>>
    extends BlockExecutionUnitResult<
        ID, //
        ITEM,
        ITEM_DETAIL,
        BlockItemDuplicatePrecheck> {
  BlockDuplicateItemResult({
    super.precheck,
    super.errorInfo,
  });

  @override
  bool get successForFirst {
    if (precheck != null) {
      return false;
    }
    return errorInfo == null;
  }
}