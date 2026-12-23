part of '__action.dart';

abstract class StorageBackendAction extends Action {
  late final StorageBackendActionConfig config;

  StorageBackendAction({
    required super.needToConfirm,
    required super.actionInfo,
  }) {
    config = defineActionConfig();
  }

  @override
  @OverridableMethodAnnotation()
  ActionKind get actionKind;

  @protected
  StorageBackendActionConfig defineActionConfig();

  @protected
  Future<ApiResult<void>> performBackendOperation();
}
