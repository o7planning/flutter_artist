part of '../core.dart';

/// Coordinates module memory retention (via pinned routes in
/// [UserWorkspaceState]), orphan evaluation, and garbage collection across
/// active [Shelf] and [Activity] instances.
class _GarbageCollector {
  bool _running = false;
  Future<void>? _currentRun;

  _GarbageCollector();

  // ***************************************************************************
  // ***************************************************************************

  /// Evaluates mount/orphan status for all currently active shelves and
  /// activities (e.g., after a workspace item is unpinned).
  void checkToRemoveAllModules() {
    for (final Shelf shelf in FlutterArtist.storage._shelfMap.values.toList()) {
      _checkToRemoveShelf(shelf);
    }
    for (final Activity activity
    in FlutterArtist.storage.desk._activityMap.values.toList()) {
      _checkToRemoveActivity(activity);
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void _checkToRemoveShelf(Shelf shelf) {
    final bool hasMountedUiComponent = shelf.ui.hasMountedViews();
    if (!hasMountedUiComponent) {
      switch (shelf.config.releasePolicy) {
        case ShelfReleasePolicy.retain:
          print(
              "[FLUTTER_ARTIST] ---------> RETAIN_IN_MEMORY: ${getClassName(
                  shelf)}");
          return;
        case ShelfReleasePolicy.unmount:
          print(
              "[FLUTTER_ARTIST] ---------> MARK_TO_RELEASE_AND_PRUNE: ${getClassName(
                  shelf)} - ${DateTime.now()}");
          shelf._markAsOrphaned(true);
          return;
      }
    } else {
      print(
          "[FLUTTER_ARTIST] ---------> SET ORPHANED FALSE: ${getClassName(
              shelf)} - ${DateTime.now()}");
      shelf._markAsOrphaned(false);
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void _checkToRemoveActivity(Activity activity) {
    final bool hasMountedUiComponent = activity.ui.hasMountedViews();
    if (!hasMountedUiComponent) {
      switch (activity.config.releasePolicy) {
        case ActivityReleasePolicy.retain:
          print(
              "[FLUTTER_ARTIST] ---------> RETAIN_IN_MEMORY: ${getClassName(
                  activity)}");
          return;
        case ActivityReleasePolicy.unmount:
          print(
              "[FLUTTER_ARTIST] ---------> MARK_TO_RELEASE_AND_PRUNE: ${getClassName(
                  activity)} - ${DateTime.now()}");
          activity._markAsOrphaned(true);
          return;
      }
    } else {
      print(
          "[FLUTTER_ARTIST] ---------> SET ORPHANED FALSE: ${getClassName(
              activity)} - ${DateTime.now()}");
      activity._markAsOrphaned(false);
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Collects eligible orphaned shelves and activities whose retention interval
  /// has elapsed, skipping any module retained by a pinned route.
  void collectGarbage() {
    final DateTime now = FlutterArtist.clock.now();
    final int intervalMs =
        FlutterArtist.appConfig.garbageCollectionInterval.inMilliseconds;

    final Map<String, Shelf> shelfMap = FlutterArtist.storage._shelfMap;
    for (final String key in shelfMap.keys.toList()) {
      final Shelf? shelf = shelfMap[key];
      if (shelf == null) continue;
      if (shelf.pinnedInWorkspace) continue;
      final DateTime? orphanedAt = shelf.orphanedAt;
      if (orphanedAt == null) continue;

      if (now
          .difference(orphanedAt)
          .inMilliseconds >= intervalMs) {
        final Shelf? removed = shelfMap.remove(key);
        if (removed != null) {
          FlutterArtist.userWorkspace._removeRecentModule(removed);
        }
      }
    }

    final Map<String, Activity> activityMap =
        FlutterArtist.storage.desk._activityMap;
    for (final String key in activityMap.keys.toList()) {
      final Activity? activity = activityMap[key];
      if (activity == null) continue;
      if (activity.pinnedInWorkspace) continue;
      final DateTime? orphanedAt = activity.orphanedAt;
      if (orphanedAt == null) continue;

      if (now
          .difference(orphanedAt)
          .inMilliseconds >= intervalMs) {
        final Activity? removed = activityMap.remove(key);
        if (removed != null) {
          FlutterArtist.userWorkspace._removeRecentModule(removed);
        }
        print("Unmount $key");
      }
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  Future<void> runOnce() {
    if (_running) {
      return _currentRun!;
    }
    _running = true;

    final future = Future.sync(() {
      collectGarbage();
    });

    _currentRun = future.whenComplete(() {
      _running = false;
      _currentRun = null;
    });
    return future;
  }
}
