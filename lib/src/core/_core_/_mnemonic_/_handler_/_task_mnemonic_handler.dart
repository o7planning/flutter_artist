part of '../../core.dart';

/// Handles keyboard [MnemonicShortcut] actions when focus resides inside a
/// [TaskFormView] or [TaskView].
class _TaskMnemonicHandler {
  static KeyEventResult handleKeyEvent({
    required BuildContext context,
    required Task task,
    required TaskScreenNavigationContext? screenNavigationContext,
    required KeyEvent event,
  }) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final bool isCycleLocked =
        FlutterArtist.executor.isBusy || FlutterArtist.isFieldChangeCycleActive;
    final bool isDebounceLocked = FlutterArtist.hasPendingFieldTextDebounce;

    final List<MnemonicScope> scopes = [
      if (task.formModel != null) task.formModel!,
      task,
    ];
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

      case MnemonicShortcut.submit:
      case MnemonicShortcut.save:
        () async {
          final result = await task.submit();
          final NavigationIntent? intent =
              screenNavigationContext?.submitNavigationIntent;
          if (intent != null && context.mounted) {
            task._processNavigationIntent(
              context,
              result: result,
              intent: intent,
            );
          }
        }();
        return KeyEventResult.handled;

      case MnemonicShortcut.restart:
      case MnemonicShortcut.refresh:
        () async {
          final result = await task.restart();
          final NavigationIntent? intent =
              screenNavigationContext?.restartNavigationIntent;
          if (intent != null && context.mounted) {
            task._processNavigationIntent(
              context,
              result: result,
              intent: intent,
            );
          }
        }();
        return KeyEventResult.handled;

      case MnemonicShortcut.reset:
        task.resetForm();
        return KeyEventResult.handled;

      case MnemonicShortcut.debugFormModel:
        task.showDebugFormModelInspector();
        return KeyEventResult.handled;

      default:
        return KeyEventResult.ignored;
    }
  }
}
