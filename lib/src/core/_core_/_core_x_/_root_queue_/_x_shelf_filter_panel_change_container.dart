part of '../../core.dart';

/// Composite [XRootQueueItem] using a flat two-slot (active vs. next) buffer to
/// coordinate live [FilterPanel] edits, text-input debouncing, and bound queries
/// ([_XShelfFilterModelQuery], [_XShelfBlockQuery], [_XShelfScalarQuery], [_XShelfLovQuery]).
///
/// - **Slot 1 (`*1`)**: The active cycle currently executing (Stage 1: panel change,
///   Stage 2: debounce delay, Stage 3: query). Any edits arriving *before* Stage 3
///   starts coalesce directly into Slot 1 and reset its debounce timer.
/// - **Slot 2 (`*2`)**: The coalescing buffer for edits arriving *while* Slot 1 is
///   already executing Stage 3. Once `_query1` completes, Slot 2 is promoted into
///   Slot 1 in-place without nested containers.
class _XShelfFilterPanelChangeContainer extends XRootQueueItem {
  final FilterModel filterModel;

  // Slot 1: Active cycle
  _XShelfFilterPanelChange? _filterPanelChange1;
  Duration _delayTime1 = Duration.zero;
  bool _needsDelay1 = false;
  _XShelfBaseQuery? _query1;

  // Slot 2: Next coalesced cycle (populated only while Slot 1 is in Stage 3)
  _XShelfFilterPanelChange? _filterPanelChange2;
  Duration _delayTime2 = Duration.zero;
  bool _needsDelay2 = false;
  _XShelfBaseQuery? _query2;

  bool _slot1QueryStarted = false;
  bool _slot1CommittedBeforeQuery = false;

  Timer? _activeDelayTimer;
  Completer<void>? _activeDelayCompleter;

  _XShelfFilterPanelChangeContainer({
    required this.filterModel,
  });

  static String createFullName(FilterModel filterModel) {
    return "@XShelfFilterPanelChangeContainer-${filterModel.shelf.name}-${filterModel.name}";
  }

  @override
  String get _fullName => createFullName(filterModel);

  /// Registers or replaces the pending [_XShelfFilterPanelChange].
  ///
  /// - If Slot 1 has not started Stage 3 yet, updates Slot 1 in-place and resets
  ///   any active debounce timer.
  /// - If Slot 1 is already running Stage 3, coalesces into Slot 2.
  void setFilterPanelChange(
    _XShelfFilterPanelChange change, {
    required Duration delayTime,
  }) {
    if (_slot1QueryStarted) {
      _filterPanelChange2 = change;
      _delayTime2 = delayTime;
      _needsDelay2 = delayTime > Duration.zero;
      return;
    }

    _filterPanelChange1 = change;
    _delayTime1 = delayTime;
    _slot1CommittedBeforeQuery = false;

    final Completer<void>? activeCompleter = _activeDelayCompleter;
    if (activeCompleter != null && !activeCompleter.isCompleted) {
      _activeDelayTimer?.cancel();
      if (delayTime > Duration.zero) {
        _activeDelayTimer = Timer(delayTime, () {
          if (!activeCompleter.isCompleted) {
            activeCompleter.complete();
          }
        });
      } else {
        activeCompleter.complete();
      }
      _needsDelay1 = false;
    } else {
      _needsDelay1 = delayTime > Duration.zero;
    }
  }

  /// Registers or replaces the pending [_XShelfBaseQuery] (FilterModel, Block,
  /// Scalar, or LovModel query owned by [filterModel]).
  ///
  /// - If Slot 1 has not started Stage 3 yet, updates `_query1`.
  /// - If Slot 1 is already running Stage 3, coalesces into `_query2`.
  /// - If [fallbackPanelChange] is provided and no panel change was registered
  ///   yet for the target slot, installs [fallbackPanelChange] so draft criteria
  ///   always stay synchronized with the latest UI values before querying.
  void setQuery(
    _XShelfBaseQuery query, {
    _XShelfFilterPanelChange? fallbackPanelChange,
    Duration defaultDelayTimeIfNew = Duration.zero,
  }) {
    if (_slot1QueryStarted) {
      _query2 = query;
      if (_filterPanelChange2 == null && fallbackPanelChange != null) {
        _filterPanelChange2 = fallbackPanelChange;
      }
      if (!_needsDelay2 && defaultDelayTimeIfNew > Duration.zero) {
        _delayTime2 = defaultDelayTimeIfNew;
        _needsDelay2 = true;
      }
      return;
    }

    _query1 = query;
    _slot1CommittedBeforeQuery = false;

    if (_filterPanelChange1 == null && fallbackPanelChange != null) {
      _filterPanelChange1 = fallbackPanelChange;
    }

    // Pre-arm debounce delay if query() fired before _onChangeFromFilterPanel()
    // within the same keystroke frame.
    if (!_needsDelay1 &&
        _activeDelayCompleter == null &&
        defaultDelayTimeIfNew > Duration.zero) {
      _delayTime1 = defaultDelayTimeIfNew;
      _needsDelay1 = true;
    }
  }

  /// Cancels any active debounce timer and clears all queued work across both slots
  /// (e.g., when discarding draft changes).
  void cancelPendingWork() {
    _activeDelayTimer?.cancel();
    _activeDelayTimer = null;
    if (_activeDelayCompleter != null && !_activeDelayCompleter!.isCompleted) {
      _activeDelayCompleter!.complete();
    }
    _activeDelayCompleter = null;

    if (!_slot1QueryStarted) {
      _filterPanelChange1 = null;
      _delayTime1 = Duration.zero;
      _needsDelay1 = false;
      _query1 = null;
      _slot1CommittedBeforeQuery = false;
    }

    _filterPanelChange2 = null;
    _delayTime2 = Duration.zero;
    _needsDelay2 = false;
    _query2 = null;
  }

  Future<void> _awaitDelay() async {
    if (_delayTime1 <= Duration.zero) {
      return;
    }
    final completer = Completer<void>();
    _activeDelayCompleter = completer;
    _activeDelayTimer?.cancel();
    _activeDelayTimer = Timer(_delayTime1, () {
      if (!completer.isCompleted) {
        completer.complete();
      }
    });
    await completer.future;
    _activeDelayTimer = null;
    _activeDelayCompleter = null;
  }

  bool get _hasSlot2Work =>
      _filterPanelChange2 != null ||
      (_needsDelay2 && _delayTime2 > Duration.zero) ||
      _query2 != null;

  void _promoteSlot2ToSlot1() {
    _filterPanelChange1 = _filterPanelChange2;
    _delayTime1 = _delayTime2;
    _needsDelay1 = _needsDelay2;
    _query1 = _query2;

    _filterPanelChange2 = null;
    _delayTime2 = Duration.zero;
    _needsDelay2 = false;
    _query2 = null;

    _slot1QueryStarted = false;
    _slot1CommittedBeforeQuery = false;
  }

  /// Resolves the next [NxtExecutionUnit] in strict 3-stage priority for Slot 1,
  /// promoting Slot 2 into Slot 1 once `_query1` completes.
  NxtExecutionUnit? _getNextExecutionUnit({required bool debug}) {
    while (true) {
      // Stage 1: FilterPanel change (only before Stage 3 starts)
      if (!_slot1QueryStarted && _filterPanelChange1 != null) {
        final NxtExecutionUnit? next =
            _filterPanelChange1!._getNextExecutionUnit(debug: debug);
        if (next != null && next.yes) {
          return next;
        }
        _filterPanelChange1 = null;
      }

      // Stage 2: Debounce delay (only before Stage 3 starts)
      if (!_slot1QueryStarted && _needsDelay1 && _delayTime1 > Duration.zero) {
        _needsDelay1 = false;
        return NxtExecutionUnit.yes(
          executionUnit: _FilterPanelDelayExecutionUnit(
            container: this,
            executionIntent: FilterModelFilterPanelDelayIntent(
              delayTime: _delayTime1,
            ),
          ),
          info:
              "FilterPanel debounce delay (${_delayTime1.inMilliseconds}ms) for ${filterModel.name}",
          debug: debug,
        );
      }

      // Stage 3: Bound query (FilterModel, Block, Scalar, or LovModel)
      if (_query1 != null) {
        _slot1QueryStarted = true;
        if (!_slot1CommittedBeforeQuery) {
          _slot1CommittedBeforeQuery = true;
          filterModel._commitDraftSnapshotToCommitted();
        }
        final NxtExecutionUnit? next =
            _query1!._getNextExecutionUnit(debug: debug);
        if (next != null && next.yes) {
          return next;
        }
        _query1 = null;
        _slot1CommittedBeforeQuery = false;
      }

      // Slot 1 finished: promote Slot 2 if another edit arrived during Stage 3
      if (_hasSlot2Work) {
        _promoteSlot2ToSlot1();
        continue;
      }

      _slot1QueryStarted = false;
      return null;
    }
  }

  bool _hasNext() {
    if (!_slot1QueryStarted &&
        _filterPanelChange1 != null &&
        _filterPanelChange1!._getNextExecutionUnit(debug: false) != null) {
      return true;
    }
    if (!_slot1QueryStarted && _needsDelay1 && _delayTime1 > Duration.zero) {
      return true;
    }
    if (_query1 != null &&
        _query1!._getNextExecutionUnit(debug: false) != null) {
      return true;
    }
    return _hasSlot2Work;
  }
}
