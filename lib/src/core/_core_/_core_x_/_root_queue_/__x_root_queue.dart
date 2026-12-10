part of '../../core.dart';

final class _XRootQueue {
  final _xStorage = XApp();

  ///
  /// LinkedHashMap<String fullName, XRootQueueItem>().
  ///
  /// XRootQueueItem
  ///   │
  ///   ├── XShelf
  ///   │
  ///   ├── _XShelfFilterPanelChangeContainer
  ///   │
  ///   └── XActivity
  ///
  final __xRootQueueItemMap = <String, XRootQueueItem>{};

  bool hasNext() {
    for (XRootQueueItem item in __xRootQueueItemMap.values) {
      if (item is XShelf) {
        if (item._getNextExecutionUnit(debug: false) != null) {
          return true;
        }
      } else if (item is _XShelfFilterPanelChangeContainer) {
        if (item._hasNext()) {
          return true;
        }
      } else if (item is XActivity) {
        if (item._getNextExecutionUnit(debug: false) != null) {
          return true;
        }
      }
    }
    return false;
  }

  _ExecutionUnit? getNextExecutionUnit({required bool removeEmptyRootQuery}) {
    final bool debug = removeEmptyRootQuery;
    final _ExecutionUnit? exeUnit = _xStorage._getNextExecutionUnit(
      remove: removeEmptyRootQuery,
    );
    if (exeUnit != null) {
      return exeUnit;
    }
    final Set<String> rootQueueKeys = __xRootQueueItemMap.keys.toSet();
    while (true) {
      String? firstRootQueueItemName = rootQueueKeys.firstOrNull;
      if (firstRootQueueItemName == null) {
        return null;
      }
      PrintUtils.debug(debug,
          "\n\n------------------------------------------------------------------------------");
      PrintUtils.debug(debug,
          "(***) @FOUND RootQueueName: `$firstRootQueueItemName`  in rootQueueKeys: $rootQueueKeys");

      // XShelf, _XShelfFilterPanelChangeContainer, or XActivity:
      final XRootQueueItem rootQueueItem =
          __xRootQueueItemMap[firstRootQueueItemName]!;

      final NxtExecutionUnit? next;
      if (rootQueueItem is XShelf) {
        next = rootQueueItem._getNextExecutionUnit(debug: debug);
      } else if (rootQueueItem is _XShelfFilterPanelChangeContainer) {
        next = rootQueueItem._getNextExecutionUnit(debug: debug);
      } else if (rootQueueItem is XActivity) {
        next = rootQueueItem._getNextExecutionUnit(debug: debug);
      } else if (rootQueueItem is XActivityV1) {
        next = rootQueueItem._getNextExecutionUnit(debug: debug);
      } else {
        throw "TODO _getNextExecutionUnit";
      }

      if (next == null) {
        rootQueueKeys.remove(firstRootQueueItemName);
        if (removeEmptyRootQuery) {
          PrintUtils.debug(debug,
              "\n      *** REMOVE ***: RootQueueName: $firstRootQueueItemName.\n");
          __xRootQueueItemMap.remove(firstRootQueueItemName);
        }
      } else {
        return next.executionUnit!;
      }
    }
  }

  /// Finds an active [_XShelfFilterPanelChangeContainer] for [filterModel],
  /// or returns `null` if none is currently queued.
  _XShelfFilterPanelChangeContainer? _findFilterPanelChangeContainer(
    FilterModel filterModel,
  ) {
    final String key =
        _XShelfFilterPanelChangeContainer.createFullName(filterModel);
    final XRootQueueItem? item = __xRootQueueItemMap[key];
    if (item is _XShelfFilterPanelChangeContainer) {
      return item;
    }
    return null;
  }

  /// Finds or creates an active [_XShelfFilterPanelChangeContainer] for [filterModel].
  _XShelfFilterPanelChangeContainer _findOrCreateFilterPanelChangeContainer(
    FilterModel filterModel,
  ) {
    final _XShelfFilterPanelChangeContainer? existing =
        _findFilterPanelChangeContainer(filterModel);
    if (existing != null) {
      return existing;
    }
    final created = _XShelfFilterPanelChangeContainer(
      filterModel: filterModel,
    );
    __xRootQueueItemMap[created._fullName] = created;
    return created;
  }

  void _addStorageBackendActionExecutionIntent(
    StorageBackendActionIntent executionIntent,
  ) {
    _xStorage._addExecutionIntent(
      executionIntent,
    );
  }

  void _addXRootQueueItem({required XRootQueueItem xRootQueueItem}) {
    __xRootQueueItemMap[xRootQueueItem._fullName] = xRootQueueItem;
  }

  @override
  String toString() {
    return "XRootQueue: $__xRootQueueItemMap";
  }
}
