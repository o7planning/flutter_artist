part of '../core.dart';

/// Convenience helpers built on top of the core [FlutterArtistOverlayFeedback]
/// contract without forcing custom adapters to implement one-off methods.
extension FlutterArtistOverlayFeedbackX on FlutterArtistOverlayFeedback {
  /// Displays a compact toast confirming a data persist or save operation completed.
  ///
  /// Parameters:
  /// * [customMessage] Overrides the default save confirmation text.
  /// * [duration] The display window visibility lifetime before auto-dismissal (defaults to 2 seconds).
  void showSavedToast({
    String? customMessage,
    Duration duration = const Duration(seconds: 2),
  }) {
    showToast(
      message: customMessage ?? 'Successfully Saved!',
      icon: Icons.check,
      tone: ToastTone.success,
      duration: duration,
    );
  }

  /// Displays a compact toast confirming an entity deletion or erasure completed.
  ///
  /// Parameters:
  /// * [customMessage] Overrides the default erasure description template string.
  /// * [duration] The presentation visibility lifecycle lifetime (defaults to 2 seconds).
  void showDeletedToast({
    String? customMessage,
    Duration duration = const Duration(seconds: 2),
  }) {
    showToast(
      message: customMessage ?? 'Successfully Deleted!',
      icon: Icons.delete,
      tone: ToastTone.error,
      duration: duration,
    );
  }

  /// Displays a brief toast confirming clipboard copy above open dialogs.
  ///
  /// Parameters:
  /// * [message] Overrides the default clipboard confirmation text.
  /// * [duration] The display window visibility lifetime before auto-dismissal (defaults to 1 second).
  void showCopiedToast({
    String message = 'Copied to clipboard',
    Duration duration = const Duration(seconds: 1),
  }) {
    showToast(
      message: message,
      icon: Icons.check,
      tone: ToastTone.info,
      duration: duration,
    );
  }

  /// Displays a brief toast confirming a data refresh above open dialogs.
  ///
  /// Parameters:
  /// * [message] Overrides the default refresh confirmation text.
  /// * [duration] The display window visibility lifetime before auto-dismissal (defaults to 1 second).
  void showRefreshedToast({
    String message = 'Refreshed',
    Duration duration = const Duration(seconds: 1),
  }) {
    showToast(
      message: message,
      icon: Icons.refresh,
      tone: ToastTone.info,
      duration: duration,
    );
  }
}
