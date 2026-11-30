part of '../../core.dart';

/// Utility class dedicated purely to focus traversal and initial focus
/// assignment across active [_FocusableViewRegionState]s on the current route.
class RegionTraversalUtils {
  const RegionTraversalUtils._();

  /// Cycles focus to the next (`forward == true`) or previous (`forward == false`)
  /// active region on the top-most route with wrap-around.
  ///
  /// If focus currently resides outside all managed regions, rescues focus into
  /// the first (or last) eligible region. Returns `true` if focus was moved.
  static bool cycleRegion({required bool forward}) {
    final List<_FocusableViewRegionState> regions =
        _RegionDispatcher.getActiveRouteRegions();
    if (regions.isEmpty) {
      return false;
    }

    final int currentIndex =
        regions.indexWhere((region) => region.hasRegionFocus);

    // Rescue focus into FlutterArtist if focus is currently outside all managed regions.
    if (currentIndex == -1) {
      final _FocusableViewRegionState entryRegion =
          forward ? regions.first : regions.last;
      entryRegion.requestRegionFocus();
      return true;
    }

    // Cycle to the next or previous region with wrap-around.
    int targetIndex = forward ? currentIndex + 1 : currentIndex - 1;
    if (targetIndex >= regions.length) {
      targetIndex = 0;
    } else if (targetIndex < 0) {
      targetIndex = regions.length - 1;
    }

    regions[targetIndex].requestRegionFocus();
    return true;
  }

  /// Focuses the first eligible region on the current top-most layer if no
  /// FlutterArtist region currently holds focus.
  static void ensureInitialFocusOnCurrentRoute() {
    final List<_FocusableViewRegionState> regions =
        _RegionDispatcher.getActiveRouteRegions();
    if (regions.isEmpty) return;

    final bool alreadyFocused = regions.any((region) => region.hasRegionFocus);
    if (!alreadyFocused) {
      regions.first.requestRegionFocus();
    }
  }
}
