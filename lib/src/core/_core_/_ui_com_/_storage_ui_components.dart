part of '../core.dart';

/// Coordinates UI representation registrations, visibility tracking, and view rebuild cycles
/// managed directly at the global [_Storage] level.
///
/// Serves as the runtime bridge between reactive storage section widgets (e.g., [StorageSectionView],
/// [StorageSectionViewBuilder]) and the underlying storage state.
class _StorageUiComponents extends _UiComponents {
  /// The global storage instance bound to this UI coordinator.
  final _Storage storage;

  // Registered views: StorageSectionView widget states.
  final Map<_ContextProviderViewState, bool> _storageSectionViewStates = {};

  // Registered views: MnemonicControl widget states.
  final Map<_ContextProviderViewState, bool> _mnemonicControlViewStates = {};

  // ***************************************************************************
  // ***************************************************************************

  _StorageUiComponents({required this.storage});

  // ***************************************************************************
  // ***************************************************************************

  /// Aggregates all navigation route keys declared across registered storage section views.
  @override
  Set<FaRouteData> get faRouteDatas {
    return const {};
  }

  // ***************************************************************************
  // ***************************************************************************

  Map<_ContextProviderViewState, XState> _findMountedWidgetStates({
    required bool withStorageSectionView,
    required bool activeOnly,
  }) {
    final Map<_ContextProviderViewState, XState> ret = {};

    if (withStorageSectionView) {
      for (final _ContextProviderViewState ws
      in _storageSectionViewStates.keys) {
        if (ws.mounted) {
          final bool isVisible = _storageSectionViewStates[ws] ?? false;
          if (!activeOnly || isVisible) {
            ret[ws] = XState()
              .._setShowing(isVisible);
          }
        }
      }
    }

    return ret;
  }

  @override
  Map<IContextProviderViewState, XState> _debugFindAllMountedWidgetStates() {
    return _debugFindMountedWidgetStates(
      withStorageSectionView: true,
      activeOnly: true,
    );
  }

  @DebugMethodAnnotation()
  Map<IContextProviderViewState, XState> _debugFindMountedWidgetStates({
    required bool withStorageSectionView,
    required bool activeOnly,
  }) {
    return _findMountedWidgetStates(
      withStorageSectionView: withStorageSectionView,
      activeOnly: activeOnly,
    );
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks whether any StorageSectionView is actively visible on screen.
  // OLD: hasActiveUiComponent
  bool hasVisibleViews() {
    for (final _ContextProviderViewState widgetState
    in _storageSectionViewStates.keys) {
      if (!widgetState.mounted) {
        continue;
      }
      final bool visible = _storageSectionViewStates[widgetState] ?? false;
      if (visible) {
        return true;
      }
    }
    return false;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Checks whether any StorageSectionView is currently mounted in the widget tree.
  // OLD: hasMountedUiComponent
  @override
  bool hasMountedViews() {
    return _storageSectionViewStates.isNotEmpty;
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Rebuilds all mounted view representations managed directly at the storage level.
  // OLD: updateAllUiComponents
  void refreshAllViews() {
    refreshStorageSectionViews();
  }

  // ***************************************************************************
  // ***************************************************************************

  /// Rebuilds all mounted storage section views.
  // OLD: updateAllStorageSectionViews
  void refreshStorageSectionViews() {
    for (final _ContextProviderViewState widgetState
    in _storageSectionViewStates.keys) {
      if (!widgetState.mounted) {
        continue;
      }
      widgetState.refreshState(force: true);
    }
  }

  // ***************************************************************************
  // ***************************************************************************

  void _addMnemonicControlViewState({
    required _ContextProviderViewState widgetState,
    required bool isVisible,
  }) {
    _mnemonicControlViewStates[widgetState] = isVisible;
  }

  void _removeMnemonicControlViewState({
    required _ContextProviderViewState widgetState,
  }) {
    _mnemonicControlViewStates.remove(widgetState);
  }

  // ***************************************************************************
  // ***************************************************************************

  // OLD: _addShelfWidgetState
  void _addStorageSectionViewState({
    required _ContextProviderViewState widgetState,
    required bool isVisible,
  }) {
    _storageSectionViewStates[widgetState] = isVisible;
  }

  // ***************************************************************************
  // ***************************************************************************

  // OLD: _removeShelfWidgetState
  void _removeStorageSectionViewState({
    required _ContextProviderViewState widgetState,
  }) {
    _storageSectionViewStates.remove(widgetState);
  }
}
