part of '../core.dart';

/// Manages per-user workspace navigation state tied to [AppCatalog],
/// including pinned (keep-in-memory) items and recently visited items.
class UserWorkspaceState extends ChangeNotifier {
  /// Maximum number of recent [CatalogItem.itemKey]s retained in history.
  final int maxRecentItems;

  final List<String> _pinnedItemKeys = [];
  final List<String> _recentItemKeys = [];

  final List<FeatureModule> _recentModules = [];

  bool get hasRecentModule => _recentModules.isNotEmpty;

  UserWorkspaceState({
    this.maxRecentItems = 12,
    Iterable<String> initialPinnedItemKeys = const [],
    Iterable<String> initialRecentItemKeys = const [],
  }) {
    for (final String key in initialPinnedItemKeys) {
      if (key.isNotEmpty && !_pinnedItemKeys.contains(key)) {
        _pinnedItemKeys.add(key);
      }
    }
    for (final String key in initialRecentItemKeys) {
      if (key.isNotEmpty &&
          !_recentItemKeys.contains(key) &&
          _recentItemKeys.length < maxRecentItems) {
        _recentItemKeys.add(key);
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  List<FeatureModule> getRecentModules({required bool visibleOnly}) {
    List<FeatureModule> ret = [];
    for (FeatureModule module in _recentModules) {
      if (module.markedAsOrphan) {
        // continue;
      }
      if (visibleOnly) {
        if (!module.ui.hasMountedViews()) {
          continue;
        }
      }
      ret.add(module);
    }
    return ret;
  }

  // ***************************************************************************
  // ***************************************************************************

  void _addRecentModule(FeatureModule module) {
    if (_recentModules.isEmpty) {
      _recentModules.add(module);
    } else {
      if (_recentModules.first == module) {
        return;
      } else {
        int idx = _recentModules.indexOf(module);
        if (idx == -1) {
          _recentModules.insert(0, module);
        } else {
          var temp = _recentModules[0];
          _recentModules[0] = _recentModules[idx];
          _recentModules[idx] = temp;
        }
      }
    }
  }

  FeatureModule? _getRecentModule() {
    return _recentModules.isEmpty ? null : _recentModules.first;
  }

  void _removeRecentModule(FeatureModule module) {
    _recentModules.remove(module);
  }

  /// Ordered list of pinned [CatalogItem.itemKey]s.
  List<String> get pinnedItemKeys => List.unmodifiable(_pinnedItemKeys);

  /// Ordered list of recently accessed [CatalogItem.itemKey]s (most recent first).
  List<String> get recentItemKeys => List.unmodifiable(_recentItemKeys);

  /// Checks whether [itemKey] is currently pinned.
  bool isPinned(String itemKey) => _pinnedItemKeys.contains(itemKey);

  /// Pins [itemKey] if not already pinned. Returns `true` if state changed.
  bool pin(String itemKey) {
    if (itemKey.isEmpty || _pinnedItemKeys.contains(itemKey)) {
      return false;
    }
    _pinnedItemKeys.add(itemKey);
    notifyListeners();
    return true;
  }

  /// Unpins [itemKey]. Returns `true` if state changed.
  bool unpin(String itemKey) {
    final bool removed = _pinnedItemKeys.remove(itemKey);
    if (removed) {
      notifyListeners();
      FlutterArtist.garbageCollector.checkToRemoveAllModules();
    }
    return removed;
  }

  /// Toggles the pinned status of [itemKey] and returns the new pinned state.
  bool togglePin(String itemKey) {
    if (isPinned(itemKey)) {
      unpin(itemKey);
      return false;
    }
    pin(itemKey);
    return true;
  }

  /// Records a successful navigation to [itemKey], moving it to the front of
  /// [recentItemKeys] and trimming excess history beyond [maxRecentItems].
  void recordAccess(String itemKey) {
    if (itemKey.isEmpty) return;
    if (_recentItemKeys.isNotEmpty && _recentItemKeys.first == itemKey) {
      return;
    }
    _recentItemKeys.remove(itemKey);
    _recentItemKeys.insert(0, itemKey);
    if (_recentItemKeys.length > maxRecentItems) {
      _recentItemKeys.removeRange(maxRecentItems, _recentItemKeys.length);
    }
    notifyListeners();
  }

  /// Records a successful navigation by matching [routePath] against [catalog].
  /// Does nothing if [routePath] is not mapped to any [CatalogItem].
  void recordRouteAccess(AppCatalog catalog, String routePath) {
    final CatalogItem? item = catalog.findByRouteKey(routePath);
    if (item != null) {
      recordAccess(item.itemKey);
    }
  }

  /// Resolves [pinnedItemKeys] into concrete [CatalogItem]s from [catalog],
  /// silently skipping any key not present in the active catalog.
  List<CatalogItem> resolvePinnedItems(AppCatalog catalog) {
    return catalog.resolveItems(_pinnedItemKeys);
  }

  /// Resolves [recentItemKeys] into concrete [CatalogItem]s from [catalog],
  /// silently skipping any key not present in the active catalog.
  List<CatalogItem> resolveRecentItems(AppCatalog catalog) {
    return catalog.resolveItems(_recentItemKeys);
  }

  /// Removes any pinned or recent keys that are no longer present in
  /// [validItemKeys] (for example, after permissions or catalog reload).
  void pruneInvalidKeys(Set<String> validItemKeys) {
    final int beforePinned = _pinnedItemKeys.length;
    final int beforeRecent = _recentItemKeys.length;

    _pinnedItemKeys.removeWhere((String k) => !validItemKeys.contains(k));
    _recentItemKeys.removeWhere((String k) => !validItemKeys.contains(k));

    if (_pinnedItemKeys.length != beforePinned ||
        _recentItemKeys.length != beforeRecent) {
      notifyListeners();
    }
  }

  /// Clears all pinned and recent entries (e.g., on user logout).
  void clear() {
    if (_pinnedItemKeys.isEmpty && _recentItemKeys.isEmpty) return;
    _pinnedItemKeys.clear();
    _recentItemKeys.clear();
    _recentModules.clear();
    notifyListeners();
  }

  /// Serializes this workspace state to a JSON-compatible map for local storage.
  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'pinnedItemKeys': List<String>.from(_pinnedItemKeys),
      'recentItemKeys': List<String>.from(_recentItemKeys),
    };
  }

  /// Serializes this workspace state to a JSON string.
  String toJsonString() => jsonEncode(toJson());

  /// Restores a [UserWorkspaceState] from a JSON map.
  factory UserWorkspaceState.fromJson(
    Map<String, dynamic> json, {
    int maxRecentItems = 12,
  }) {
    final List<String> pinned =
        (json['pinnedItemKeys'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList();
    final List<String> recent =
        (json['recentItemKeys'] as List<dynamic>? ?? const [])
            .whereType<String>()
            .toList();
    return UserWorkspaceState(
      maxRecentItems: maxRecentItems,
      initialPinnedItemKeys: pinned,
      initialRecentItemKeys: recent,
    );
  }

  /// Restores a [UserWorkspaceState] from a raw JSON string.
  factory UserWorkspaceState.fromJsonString(
    String source, {
    int maxRecentItems = 12,
  }) {
    final dynamic decoded = jsonDecode(source);
    if (decoded is Map<String, dynamic>) {
      return UserWorkspaceState.fromJson(
        decoded,
        maxRecentItems: maxRecentItems,
      );
    }
    return UserWorkspaceState(maxRecentItems: maxRecentItems);
  }
}

/// Extension helpers for persisting, restoring, and synchronizing
/// [UserWorkspaceState] with the active [AppCatalog] and session lifecycle.
extension UserWorkspaceStatePersistenceExt on UserWorkspaceState {
  /// Exports workspace state as a JSON string ready for local storage.
  String exportStateJson() => toJsonString();

  /// Restores workspace state from [jsonString] and prunes any keys that are no
  /// longer valid in [catalog] (when provided).
  static UserWorkspaceState restoreStateFromJson(
    String? jsonString, {
    AppCatalog? catalog,
    int maxRecentItems = 12,
  }) {
    if (jsonString == null || jsonString.trim().isEmpty) {
      return UserWorkspaceState(maxRecentItems: maxRecentItems);
    }
    try {
      final UserWorkspaceState restored = UserWorkspaceState.fromJsonString(
        jsonString,
        maxRecentItems: maxRecentItems,
      );
      if (catalog != null) {
        final Set<String> validKeys = <String>{
          for (final CatalogItem item in catalog.items) item.itemKey,
        };
        restored.pruneInvalidKeys(validKeys);
      }
      return restored;
    } catch (_) {
      // Fallback to an empty workspace state if persisted JSON is malformed.
      return UserWorkspaceState(maxRecentItems: maxRecentItems);
    }
  }
}
