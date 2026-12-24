part of '__precheck_utils.dart';

class BlockItemDuplicatePrecheckUtils {
  static Actionable<BlockItemDuplicatePrecheck>
      checkBeforeDuplicateCurrentItem<ITEM>({
    required bool checkBusy,
    required bool isBusy,
    required bool hasForm,
    required ITEM? currentItem,
    required BlockDataState blockDataState,
    required bool isShelfFresh,
    required bool checkAllow,
    required CheckAllowResult Function() checkDuplicateAllowed,
  }) {
    if (checkBusy && isBusy) {
      return Actionable.no(errCode: BlockItemDuplicatePrecheck.busy);
    }
    if (!hasForm) {
      return Actionable.no(errCode: BlockItemDuplicatePrecheck.noForm);
    }
    if (currentItem == null) {
      return Actionable.no(errCode: BlockItemDuplicatePrecheck.noTarget);
    }
    switch (blockDataState) {
      case BlockDataStateNone():
        return Actionable.no(
          errCode: BlockItemDuplicatePrecheck.blockInNoneState,
        );
      case BlockDataStatePending():
        return Actionable.no(
          errCode: BlockItemDuplicatePrecheck.blockInPendingState,
        );
      case BlockDataStateLoadedStale():
        return Actionable.no(
          errCode: BlockItemDuplicatePrecheck.blockInStaleState,
        );
      case BlockDataStateLoadedFresh():
        break;
    }
    if (!isShelfFresh) {
      return Actionable.no(errCode: BlockItemDuplicatePrecheck.shelfNotFresh);
    }
    if (checkAllow) {
      final CheckAllowResult result = checkDuplicateAllowed();
      switch (result.result) {
        case CheckAllow.allow:
          return Actionable.yes();
        case CheckAllow.notAllow:
          return Actionable.no(errCode: BlockItemDuplicatePrecheck.notAllowed);
        case CheckAllow.error:
          return Actionable.no(
            errCode: BlockItemDuplicatePrecheck.checkAllowMethodError,
            errorInfo: result.errorInfo,
          );
      }
    }
    return Actionable.yes();
  }
}
