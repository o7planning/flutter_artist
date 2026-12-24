part of '../core.dart';

sealed class BlockCurrentItemModelExecutionIntent<
        ID extends Comparable, //
        ITEM extends Identifiable<ID>,
        ITEM_DETAIL extends Identifiable<ID>,
        PRECHECK,
        EXECUTION_RESULT extends ExecutionUnitResult<PRECHECK>>
    extends ExecutionIntent<PRECHECK, EXECUTION_RESULT> {
  BlockCurrentItemModelExecutionIntent();
}

final class BlockCurrentItemModelPrepareFormToCreateItemIntent<
        ID extends Comparable, //
        ITEM extends Identifiable<ID>,
        ITEM_DETAIL extends Identifiable<ID>> //
    extends BlockCurrentItemModelExecutionIntent<
        ID, //
        ITEM,
        ITEM_DETAIL,
        BlockItemCreationPrecheck,
        BlockPrepareItemCreationResult<ID, ITEM, ITEM_DETAIL>> {
  final bool initDirty;
  final FormPatch? formPatch;

  BlockCurrentItemModelPrepareFormToCreateItemIntent({
    required this.initDirty,
    required this.formPatch,
  });
}

final class BlockCurrentItemModelClearCurrentItemIntent<
        ID extends Comparable, //
        ITEM extends Identifiable<ID>,
        ITEM_DETAIL extends Identifiable<ID>> //
    extends BlockCurrentItemModelExecutionIntent<
        ID, //
        ITEM,
        ITEM_DETAIL,
        BlockClearCurrentItemPrecheck,
        BlockClearCurrentItemResult<ID, ITEM, ITEM_DETAIL>> {
  BlockCurrentItemModelClearCurrentItemIntent();
}

final class BlockCurrentItemModelSetCurrentItemIntent<
        ID extends Comparable, //
        ITEM extends Identifiable<ID>,
        ITEM_DETAIL extends Identifiable<ID>> //
    extends BlockCurrentItemModelExecutionIntent<
        ID, //
        ITEM,
        ITEM_DETAIL,
        BlockSetCurrentItemPrecheck,
        BlockSetCurrentItemResult<ID, ITEM, ITEM_DETAIL>> {
  final BlockSetCurrentItemDirective setCurrentItemDirective;
  final List<ITEM> newQueriedList;
  final ITEM? inputCandidateCurrItem;
  final bool forceReloadItem;
  final FormLoadHint? formLoadHint;

  BlockCurrentItemModelSetCurrentItemIntent({
    required this.setCurrentItemDirective,
    required this.newQueriedList,
    required this.inputCandidateCurrItem,
    required this.forceReloadItem,
    required this.formLoadHint,
  });
}

final class BlockCurrentItemModelDuplicateCurrentItemIntent<
        ID extends Comparable, //
        ITEM extends Identifiable<ID>,
        ITEM_DETAIL extends Identifiable<ID>> //
    extends BlockCurrentItemModelExecutionIntent<
        ID, //
        ITEM,
        ITEM_DETAIL,
        BlockItemDuplicatePrecheck,
        BlockDuplicateItemResult<ID, ITEM, ITEM_DETAIL>> {
  final bool initDirty;

  BlockCurrentItemModelDuplicateCurrentItemIntent({
    required this.initDirty,
  });
}

final class BlockCurrentItemModelDoneIntent<
        ID extends Comparable, //
        ITEM extends Identifiable<ID>,
        ITEM_DETAIL extends Identifiable<ID>>
    extends BlockCurrentItemModelExecutionIntent<
        ID, //
        ITEM,
        ITEM_DETAIL,
        dynamic,
        EmptyExecutionUnitResult> {
  final String lastIntentInfo;

  BlockCurrentItemModelDoneIntent({required this.lastIntentInfo});
}
