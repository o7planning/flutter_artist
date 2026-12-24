part of '_enums.dart';

enum ExecutionUnitType {
  shelfQuery,
  shelfInternalReact,
  //
  storageBackendAction,
  empty,
  //
  blockClearCurrentItem,
  blockDeleteItem,
  blockDeleteItems,
  blockPrepareToCreateItem,
  blockQuery,
  blockBackendAction,
  blockQuickChildBlockItems,
  blockQuickCreateItem,
  blockBackendCreateItem,
  blockQuickUpdateItem,
  blockBackendUpdateItem,
  blockSetItemAsCurrent,
  blockClear,
  blockDuplicateCurrentItem,
  //
  filterModelLoadData,
  filterModelFilterPanelChanged,
  //
  formModelPatchFormFields,
  formModelLoadData,
  formModelSaveForm,
  formModelFormViewChanged,
  //
  scalarQuery,
  scalarClear,
  scalarBackendAction,
  scalarLoadExtraData,
  //
  task,
  stage,
  prozess,
  activity,
  //
  lovClear,
  lovQuery;

  String asDebugExecutionUnit([String? forName]) {
    if (forName == null) {
      return "<b>$name</b> execution unit";
    } else {
      return "<b>$name($forName)</b> execution unit";
    }
  }
}
