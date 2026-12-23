import 'package:flutter_artist_core/flutter_artist_core.dart';

import '../_core_/_enums_/_enums.dart';
import '../action/__action.dart';
import '../typedef/typedefs.dart';

class BroadcastBackendEventsAction extends StorageBackendAction {
  final List<Type> events;

  BroadcastBackendEventsAction({
    required super.needToConfirm,
    String? actionInfo,
    required this.events,
  }) : super(actionInfo: actionInfo ?? "Broadcast events $events");

  @override
  ActionKind get actionKind => ActionKind.general;

  @override
  StorageBackendActionConfig defineActionConfig() {
    return StorageBackendActionConfig(
      broadcastEvents: events,
    );
  }

  @override
  Future<ApiResult<void>> performBackendOperation() async {
    return ApiResult.success();
  }

  @override
  CustomConfirmation? createCustomConfirmation() {
    return null;
  }
}
