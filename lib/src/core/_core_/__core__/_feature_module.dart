part of '../core.dart';

abstract class FeatureModule extends _Core {
  DateTime? __orphanedAt;

  DateTime? get orphanedAt => __orphanedAt;

  bool get markedAsOrphan => __orphanedAt != null;

  /// All normalized route paths (e.g., `'/employee-03a'`) that this module has
  /// been associated with or opened during its lifetime.
  final Set<String> _visitedRouteKeys = <String>{};

  Set<String> get visitedRouteKeys =>
      Set<String>.unmodifiable(_visitedRouteKeys);

  String get name;

  _ModuleUiComponents get ui;

  // ***************************************************************************
  // *** Constructor ***
  // ***************************************************************************

  FeatureModule();

  // ***************************************************************************
  // ***************************************************************************

  /// Returns `true` if this module has visited any route currently pinned in
  /// [FlutterArtist.userWorkspace] and should be retained in memory across
  /// route pops or pruning.
  bool get pinnedInWorkspace {
    final List<String> pinnedItemKeys =
        FlutterArtist.userWorkspace.pinnedItemKeys;
    if (pinnedItemKeys.isEmpty || _visitedRouteKeys.isEmpty) {
      return false;
    }

    final AppCatalog? catalog =
        FlutterArtist.globalsManager.permittedAppCatalog;
    if (catalog == null) {
      return false;
    }

    final Set<String> pinnedRouteKeys = <String>{};
    for (final String itemKey in pinnedItemKeys) {
      final CatalogItem? item = catalog.findByItemKey(itemKey);
      if (item != null) {
        final String normalizedRoute = _normalizeRouteKey(item.routeKey);
        if (normalizedRoute.isNotEmpty) {
          pinnedRouteKeys.add(normalizedRoute);
        }
      }
    }

    if (pinnedRouteKeys.isEmpty) {
      return false;
    }

    for (final String visitedKey in _visitedRouteKeys) {
      if (pinnedRouteKeys.contains(visitedKey)) {
        return true;
      }
    }
    return false;
  }

  // ***************************************************************************

  static String _normalizeRouteKey(String? rawPath) {
    if (rawPath == null || rawPath
        .trim()
        .isEmpty) return '';
    final String parsedPath = Uri
        .tryParse(rawPath)
        ?.path ?? rawPath;
    if (parsedPath.length > 1 && parsedPath.endsWith('/')) {
      return parsedPath.substring(0, parsedPath.length - 1);
    }
    return parsedPath;
  }

  /// Records a route path visited by this module.
  void _addVisitedRouteKey(String? rawPath) {
    final String normalized = _normalizeRouteKey(rawPath);
    if (normalized.isEmpty) return;
    _visitedRouteKeys.add(normalized);
  }

  /// Checks whether this module has visited any route currently pinned in
  /// [UserWorkspaceState].
  bool isPinnedInWorkspace() {
    final List<String> pinnedItemKeys =
        FlutterArtist.userWorkspace.pinnedItemKeys;
    if (pinnedItemKeys.isEmpty || _visitedRouteKeys.isEmpty) {
      return false;
    }

    final AppCatalog? catalog =
        FlutterArtist.globalsManager.permittedAppCatalog;
    if (catalog == null) {
      return false;
    }

    final Set<String> pinnedRouteKeys = <String>{};
    for (final String itemKey in pinnedItemKeys) {
      final CatalogItem? item = catalog.findByItemKey(itemKey);
      if (item != null) {
        final String normalized = _normalizeRouteKey(item.routeKey);
        if (normalized.isNotEmpty) {
          pinnedRouteKeys.add(normalized);
        }
      }
    }

    if (pinnedRouteKeys.isEmpty) {
      return false;
    }

    for (final String visitedKey in _visitedRouteKeys) {
      if (pinnedRouteKeys.contains(visitedKey)) {
        return true;
      }
    }
    return false;
  }

  // ***************************************************************************

  void _markAsOrphaned(bool orphaned) {
    if (orphaned) {
      __orphanedAt = DateTime.now();
    } else {
      __orphanedAt = null;
    }
  }

  // ***************************************************************************

  Actionable<ShowDebugInspectorPrecheck> checkBeforeShowDebugInspector() {
    return ShowDebugInspectorPrecheckUtils.checkBeforeShowDebugInspector(
      loggedInUser: FlutterArtist.loggedInUser,
      requiresRecentModule: false,
      hasRecentModule: true,
    );
  }

  // ***************************************************************************

  Future<Actionable<ShowDebugInspectorPrecheck>>
  showDebugModuleStructureInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    BuildContext context = FlutterArtistCore.context;
    await DebugFeatureModuleStructureInspectorDialog.show(
      context: context,
      module: this,
    );
    return actionable;
  }

  // ***************************************************************************

  Future<Actionable<ShowDebugInspectorPrecheck>> showDebugUiContextInspector({
    bool showErrorSnackBar = true,
  }) async {
    final actionable = checkBeforeShowDebugInspector();
    if (!actionable.yes) {
      if (showErrorSnackBar) {
        final ShowDebugInspectorPrecheck err = actionable.errCode!;
        this.showErrorSnackBar(
          message: err.message,
          errorDetails: err.details,
        );
      }
      return actionable;
    }
    BuildContext context = FlutterArtistCore.context;
    await DebugUiContextInspectorDialog.show(
      context: context,
      module: this,
    );
    return actionable;
  }
}
