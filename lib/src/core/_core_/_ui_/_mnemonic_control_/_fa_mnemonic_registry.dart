part of '../../core.dart';

/// Central registry for active [MnemonicControl] bindings, conflict resolution,
/// and pulse highlight triggers (`Ctrl/Cmd + Shift + ?`).
class FaMnemonicRegistry {
  final Map<String, List<FaMnemonicEntry>> _entriesByKey =
      <String, List<FaMnemonicEntry>>{};

  /// Incremented whenever the user presses `Ctrl/Cmd + Shift + ?` to flash a
  /// 1-second highlight across all active [MnemonicControl] widgets.
  final ValueNotifier<int> peekPulseTrigger = ValueNotifier<int>(0);

  /// Maps conflicting [MnemonicControl] owners to their 1-based choice number
  /// (`1..9`) while [_FaMnemonicConflictDialog] is open.
  final ValueNotifier<Map<Object, int>> conflictBadgesNotifier =
      ValueNotifier<Map<Object, int>>(const <Object, int>{});

  bool _isConflictDialogOpen = false;

  FaMnemonicConflictHandler? onConflict;

  bool get isConflictDialogOpen => _isConflictDialogOpen;

  /// Triggers a 1-second visual highlight on all currently active
  /// [MnemonicControl] widgets on the top-most interaction layer.
  void triggerPeekPulse() {
    if (_isConflictDialogOpen) {
      return;
    }
    peekPulseTrigger.value++;
  }

  void _setConflictCandidates(List<FaMnemonicEntry> candidates) {
    final Map<Object, int> badges = <Object, int>{};
    final int count = candidates.length > 9 ? 9 : candidates.length;
    for (int i = 0; i < count; i++) {
      badges[candidates[i].owner] = i + 1;
    }
    conflictBadgesNotifier.value = Map<Object, int>.unmodifiable(badges);
  }

  void _clearConflictCandidates() {
    if (conflictBadgesNotifier.value.isEmpty) {
      return;
    }
    conflictBadgesNotifier.value = const <Object, int>{};
  }

  void register(FaMnemonicEntry entry) {
    final String normalized = MnemonicControlShortcut.normalizeKey(
      entry.mnemonicKey,
    );
    if (normalized.isEmpty) {
      return;
    }

    final List<FaMnemonicEntry> list =
        _entriesByKey.putIfAbsent(normalized, () => <FaMnemonicEntry>[]);
    list.removeWhere((FaMnemonicEntry e) => e.owner == entry.owner);
    list.add(entry);
  }

  void unregister({
    required String mnemonicKey,
    required Object owner,
  }) {
    final String normalized = MnemonicControlShortcut.normalizeKey(mnemonicKey);
    final List<FaMnemonicEntry>? list = _entriesByKey[normalized];
    if (list == null) {
      return;
    }
    list.removeWhere((FaMnemonicEntry e) => e.owner == owner);
    if (list.isEmpty) {
      _entriesByKey.remove(normalized);
    }
  }

  List<FaMnemonicEntry> activeEntriesFor(String mnemonicKey) {
    final String normalized = MnemonicControlShortcut.normalizeKey(mnemonicKey);
    final List<FaMnemonicEntry>? list = _entriesByKey[normalized];
    if (list == null || list.isEmpty) {
      return const <FaMnemonicEntry>[];
    }
    return list
        .where((FaMnemonicEntry e) => e.canInvoke)
        .toList(growable: false);
  }

  /// Dispatches [mnemonicKey] on `KeyDownEvent`.
  /// - 0 active entries: returns `false`.
  /// - 1 active entry: invokes immediately and returns `true`.
  /// - 2+ active entries: opens conflict quick-selection dialog and returns `true`.
  bool dispatch(BuildContext context, String mnemonicKey) {
    if (_isConflictDialogOpen) {
      return true;
    }

    final String normalized = MnemonicControlShortcut.normalizeKey(mnemonicKey);
    final List<FaMnemonicEntry> active = activeEntriesFor(normalized);
    if (active.isEmpty) {
      return false;
    }

    if (active.length == 1) {
      active.first.invoke();
      return true;
    }

    if (onConflict != null) {
      onConflict!(context, normalized, active);
      return true;
    }

    _openDefaultConflictDialog(context, normalized, active);
    return true;
  }

  void _openDefaultConflictDialog(
    BuildContext context,
    String mnemonicKey,
    List<FaMnemonicEntry> candidates,
  ) {
    if (_isConflictDialogOpen) {
      return;
    }
    _isConflictDialogOpen = true;
    _setConflictCandidates(candidates);

    _FaMnemonicConflictDialog.show(
      context: context,
      mnemonicKey: mnemonicKey,
      candidates: candidates,
    ).then((FaMnemonicEntry? selected) {
      if (selected != null) {
        // Invoke after the conflict dialog route has popped cleanly.
        SchedulerBinding.instance.addPostFrameCallback((_) {
          selected.invoke();
        });
      }
    }).whenComplete(() {
      _clearConflictCandidates();
      _isConflictDialogOpen = false;
    });
  }
}
