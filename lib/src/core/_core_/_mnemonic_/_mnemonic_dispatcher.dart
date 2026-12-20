part of '../core.dart';

/// Central registry and dispatcher for [ControlMnemonic] widgets and view-level
/// [MnemonicShortcut] actions.
class _MnemonicDispatcher {
  static final Set<ControlMnemonicState> _registeredControls = {};

  static void register(ControlMnemonicState control) {
    _registeredControls.add(control);
  }

  static void unregister(ControlMnemonicState control) {
    _registeredControls.remove(control);
  }

  /// Extract key characters based on PhysicalKey to bypass OS interference
  /// (such as Dead Keys on macOS or Vietnamese input methods).
  static String _extractCharKey(KeyEvent event) {
    final String? physicalName = event.physicalKey.debugName;
    if (physicalName != null) {
      if (physicalName.startsWith("Key ") && physicalName.length == 5) {
        return physicalName.substring(4, 5).toUpperCase();
      }
      if (physicalName.startsWith("Digit ") && physicalName.length == 7) {
        return physicalName.substring(6, 7);
      }
    }
    final String fallback = event.logicalKey.keyLabel.trim().toUpperCase();
    return fallback.length == 1 ? fallback : '';
  }

  /// Resolves the active [MnemonicShortcut] matching the given hardware [event], if any.
  static MnemonicShortcut? resolveShortcut(KeyEvent event) {
    final HardwareKeyboard keyboard = HardwareKeyboard.instance;

    for (final MnemonicShortcut shortcut in MnemonicShortcut.values) {
      if (shortcut.matches(event, keyboard)) {
        return shortcut;
      }
    }
    return null;
  }

  static List<ControlMnemonicState> _findMatchingCandidates(KeyEvent event) {
    if (event is! KeyDownEvent) return const [];

    final String keyLabel = _extractCharKey(event);
    if (keyLabel.isEmpty) return const [];

    final HardwareKeyboard keyboard = HardwareKeyboard.instance;
    return _registeredControls
        .where(
          (c) =>
              c.mounted &&
              c.charKey == keyLabel &&
              c.modifier.isPressed(keyboard) &&
              c.isActionEnabled,
        )
        .toList();
  }

  /// Checks whether [event] matches any enabled [ControlMnemonic] within [scopes]
  /// (or unscoped) without executing its callback.
  static bool hasMatchingRegisteredControl(
    KeyEvent event, {
    required List<MnemonicScope> scopes,
  }) {
    final List<ControlMnemonicState> candidates =
        _findMatchingCandidates(event);
    if (candidates.isEmpty) return false;

    for (final MnemonicScope targetScope in scopes) {
      for (final ControlMnemonicState control in candidates) {
        if (identical(control.scope, targetScope)) {
          return true;
        }
      }
    }

    return candidates.any((ControlMnemonicState c) => c.scope == null);
  }

  /// Attempts to trigger a registered [ControlMnemonic] widget matching the
  /// pressed key combination within the given [scopes].
  static bool tryTriggerRegisteredControl(
    KeyEvent event, {
    required List<MnemonicScope> scopes,
  }) {
    final List<ControlMnemonicState> candidates =
        _findMatchingCandidates(event);
    if (candidates.isEmpty) return false;

    // 1. Match explicit scope in priority order
    for (final MnemonicScope targetScope in scopes) {
      for (final ControlMnemonicState control in candidates) {
        if (identical(control.scope, targetScope)) {
          if (control.trigger()) return true;
        }
      }
    }

    // 2. Fallback to unscoped ControlMnemonic if any
    for (final ControlMnemonicState control in candidates) {
      if (control.scope == null) {
        if (control.trigger()) return true;
      }
    }

    return false;
  }
}
