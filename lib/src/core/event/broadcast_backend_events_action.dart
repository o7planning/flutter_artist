import 'package:flutter_artist/src/core/_core_/core.dart';
import 'package:flutter_artist_core/flutter_artist_core.dart';

import '../_core_/_enums_/_enums.dart';
import '../action/__action.dart';
import '../typedef/typedefs.dart';

/// Built-in [StorageBackendAction] that broadcasts global events without
/// running a backend mutation call.
class BroadcastBackendEventsAction extends StorageBackendAction {
  final List<Type> broadcastEvents;
  final Set<String> broadcastTags;

  BroadcastBackendEventsAction({
    required super.needToConfirm,
    required this.broadcastEvents,
    this.broadcastTags = const {'*'},
    super.actionInfo,
  });

  @override
  ActionKind get actionKind => ActionKind.mix;

  @override
  StorageBackendActionConfig defineActionConfig() {
    return StorageBackendActionConfig(
      broadcastEvents: broadcastEvents,
      broadcastTags: broadcastTags,
    );
  }

  @override
  Future<ApiResult<void>> performBackendOperation() async {
    return ApiResult.success(data: null);
  }

  @override
  CustomConfirmation? createCustomConfirmation() {
    return null;
  }
}
