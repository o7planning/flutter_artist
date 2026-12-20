part of '../../core.dart';

/// Handles keyboard [MnemonicShortcut] actions when focus resides inside a [FilterPanel].
class _FilterMnemonicHandler {
  static KeyEventResult handleKeyEvent({
    required BuildContext context,
    required FilterModel filterModel,
    required FilterScreenNavigationContext? screenNavigationContext,
    required KeyEvent event,
  }) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final bool isCycleLocked =
        FlutterArtist.executor.isBusy || FlutterArtist.isFieldChangeCycleActive;
    final bool isDebounceLocked = FlutterArtist.hasPendingFieldTextDebounce;
    final List<MnemonicScope> scopes = [filterModel];

    if (isCycleLocked || isDebounceLocked) {
      if (_MnemonicDispatcher.hasMatchingRegisteredControl(
        event,
        scopes: scopes,
      )) {
        if (isDebounceLocked) {
          FlutterArtist._notifyFieldDebounceBlocked();
        }
        return KeyEventResult.handled;
      }
    } else if (_MnemonicDispatcher.tryTriggerRegisteredControl(
      event,
      scopes: scopes,
    )) {
      return KeyEventResult.handled;
    }

    final MnemonicShortcut? shortcut =
        _MnemonicDispatcher.resolveShortcut(event);
    if (shortcut == null) return KeyEventResult.ignored;

    if (isCycleLocked || isDebounceLocked) {
      if (isDebounceLocked) {
        FlutterArtist._notifyFieldDebounceBlocked();
      }
      return KeyEventResult.handled;
    }

    switch (shortcut) {
      case MnemonicShortcut.back:
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).maybePop();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;

      case MnemonicShortcut.debugFilterModel:
        filterModel.showDebugFilterModelInspector(
          locationInfo: '',
        );
        return KeyEventResult.handled;

      default:
        return KeyEventResult.ignored;
    }
  }
}
