part of '../../../core.dart';

class _XShelfShelfNaturalQuery extends _XShelfBaseQuery {
  _XShelfShelfNaturalQuery({
    required super.shelf,
  }) : super(
          xShelfType: XShelfType.naturalQuery,
        ) {
    for (XScalar leafXScalar in allLeafXScalars) {
      XScalar? xScalar = leafXScalar;
      while (true) {
        if (xScalar == null) {
          break;
        }
        bool hasXActiveUI = xScalar.scalar.ui.hasVisibleContentView(
          includeDescendants: true,
        );
        if (hasXActiveUI) {
          if (xScalar.scalar.dataState.isPending ||
              xScalar.scalar.dataState.isLoadedStale) {
            xScalar.setQueryHintToGreater(QueryHint.force);
          }
        }
        xScalar = xScalar.parentXScalar;
      }
    }
    //
    final Set<XBlock> visitedXBlocks = {};
    for (XBlock leafXBlock in allLeafXBlocks) {
      XBlock? xBlock = leafXBlock;
      while (true) {
        if (xBlock == null) {
          break;
        }
        final bool isFirstVisit = visitedXBlocks.add(xBlock);
        //
        bool blockVisibleX = xBlock.block.ui.hasBlockContext(
          includeDescendants: true,
        );
        if (blockVisibleX) {
          if (xBlock.block.dataState.isPending ||
              xBlock.block.dataState.isLoadedStale) {
            xBlock.setQueryHintToGreater(QueryHint.force);
          }
        }
        if (isFirstVisit) {
          XBlockFormModel? xBlockFormModel =
              xBlock.xBlockCurrentItemModel.xBlockFormModel;
          if (xBlockFormModel != null &&
              xBlockFormModel.formModel.ui.hasVisibleViews()) {
            if (xBlockFormModel.formModel.dataState.isPending ||
                xBlockFormModel.formModel.dataState.isFatalError ||
                xBlockFormModel.formModel.dataState.isNone) {
              // Test case: [39b]
              if (naturalMode) {
                xBlockFormModel.setForceType(FormLoadHint.auto);
              } else {
                xBlockFormModel.setForceType(FormLoadHint.force);
              }
            }
          }
        }
        xBlock = xBlock.parentXBlock;
      }
    }
    //
    // Second pass: reload stale or errored currentItem in-place without
    // requerying the entire dataset when neither this block nor any ancestor
    // is already scheduled for a dataset query.
    for (final XBlock xBlock in visitedXBlocks) {
      if (_hasSelfOrAncestorForceQuery(xBlock)) {
        continue;
      }
      final Block block = xBlock.block;
      final BlockCurrentItemModel currentItemModel =
          block.blockCurrentItemModel;
      if (!block.dataState.isLoadedFresh ||
          currentItemModel.currentItem == null ||
          !currentItemModel.dataState.isLoadedStale) {
        continue;
      }

      final XBlockFormModel? xBlockFormModel =
          xBlock.xBlockCurrentItemModel.xBlockFormModel;
      final bool formVisible = xBlockFormModel != null &&
          xBlockFormModel.formModel.ui.hasVisibleViews();
      final bool itemVisible =
          block.ui.hasItemContext(includeDescendants: true);
      if (!itemVisible && !formVisible) {
        continue;
      }

      xBlock.xBlockCurrentItemModel
          ._createAndSetBlockCurrentItemModelExecutionIntentSetCurrentItem(
        setCurrentItemDirective: formVisible
            ? BlockSetCurrentItemDirective.setAnItemAsCurrentThenLoadForm
            : BlockSetCurrentItemDirective.setAnItemAsCurrentIfNeed,
        newQueriedList: const [],
        inputCandidateCurrItem: currentItemModel.currentItem,
        forceReloadItem: true,
        formLoadHint: formVisible ? FormLoadHint.forceIfNeed : null,
      );
    }
    //
    for (XLovModel xLovModel in allXLovModels) {
      if (xLovModel.lovModel.ui.hasLovContext()) {
        if (xLovModel.lovModel.dataState.isPending ||
            xLovModel.lovModel.dataState.isLoadedStale) {
          xLovModel.setQueryHintToGreater(QueryHint.force);
        }
      }
    }
  }

  static bool _hasSelfOrAncestorForceQuery(XBlock xBlock) {
    XBlock? cursor = xBlock;
    while (cursor != null) {
      if (cursor.queryHint == QueryHint.force) {
        return true;
      }
      cursor = cursor.parentXBlock;
    }
    return false;
  }
}
