part of '../core.dart';

/// Public caller-facing contract for displaying root-overlay SnackBars and toasts.
///
/// Deliberately excludes lifecycle-sensitive overlay controls such as
/// `runWithOverlay` and `closeAllDialogs`, which remain on
/// [FlutterArtistOverlayFeedback] for framework-managed execution.
abstract interface class FlutterArtistOverlayFeedback {
  /// Dispatches a global informational status notification banner (SnackBar).
  void showInfoSnackBar({
    required String message,
    required List<String>? details,
  });

  /// Dispatches a global success status notification banner (SnackBar).
  void showSuccessSnackBar({
    required String message,
    required List<String>? details,
  });

  /// Dispatches a global warning alert banner (SnackBar).
  void showWarningSnackBar({
    required String message,
    required List<String>? details,
  });

  /// Dispatches a destructive or critical failure alert banner (SnackBar).
  void showErrorSnackBar({
    required String message,
    required List<String>? details,
  });

  /// Displays a compact, non-interactive pill toast on the rootmost overlay.
  void showToast({
    required String message,
    IconData? icon,
    ToastTone tone = ToastTone.info,
    Duration duration = const Duration(seconds: 2),
  });
}
