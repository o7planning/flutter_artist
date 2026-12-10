part of '../../core.dart';

/// Lightweight execution unit representing a resettable debounce delay inside
/// [_XShelfFilterPanelChangeContainer].
@_ExecutionUnitClassAnnotation()
class _FilterPanelDelayExecutionUnit extends _ExecutionUnit {
  final _XShelfFilterPanelChangeContainer container;

  @override
  final FilterModelFilterPanelDelayIntent executionIntent;

  _FilterPanelDelayExecutionUnit({
    required this.container,
    required this.executionIntent,
  }) : super(
          executionUnitType: ExecutionUnitType.filterModelFilterPanelChanged,
          executionIntent: executionIntent,
        );

  Future<void> awaitDelay() => container._awaitDelay();

  @override
  FilterModel get owner => container.filterModel;

  @override
  String getObjectName() {
    return container.filterModel.name;
  }

  @override
  String toString() {
    return "${getClassName(this)}(${getObjectName()}, ${executionIntent.delayTime.inMilliseconds}ms)";
  }
}
