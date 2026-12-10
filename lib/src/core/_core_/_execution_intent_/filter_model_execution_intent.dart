part of '../core.dart';

sealed class FilterModelExecutionIntent<
        PRECHECK, //
        EXECUTION_RESULT extends ExecutionUnitResult<PRECHECK>>
    extends ExecutionIntent<PRECHECK, EXECUTION_RESULT> {
  //
}

// FilterPanel change!
final class FilterModelFilterPanelChangeIntent
    extends FilterModelExecutionIntent<dynamic, EmptyExecutionUnitResult> {
  final Map<String, dynamic> formKeyInstantValuesInUI;

  FilterModelFilterPanelChangeIntent({
    required this.formKeyInstantValuesInUI,
  });
}

/// Execution intent representing a resettable debounce delay between
/// a [FilterPanel] text edit and its subsequent [FilterModel] query.
final class FilterModelFilterPanelDelayIntent
    extends FilterModelExecutionIntent<dynamic, EmptyExecutionUnitResult> {
  final Duration delayTime;

  FilterModelFilterPanelDelayIntent({
    required this.delayTime,
  });
}

final class FilterModelLoadIntent
    extends FilterModelExecutionIntent<dynamic, EmptyExecutionUnitResult> {
  // Nothing
}

final class FilterModelDoneIntent
    extends FilterModelExecutionIntent<dynamic, EmptyExecutionUnitResult> {
  // Nothing
}
