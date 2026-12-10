
part of '../core.dart';

/// Read-only forwarding facade exposing only [FlutterArtistOverlayFeedback]
/// methods so callers cannot downcast back to [FlutterArtistOverlayAdapter].
final class _OverlayFeedbackProxy implements FlutterArtistOverlayFeedback {
  final FlutterArtistOverlayAdapter _delegate;

  const _OverlayFeedbackProxy(this._delegate);

  @override
  void showInfoSnackBar({
    required String message,
    required List<String>? details,
  }) {
    _delegate.showInfoSnackBar(message: message, details: details);
  }

  @override
  void showSuccessSnackBar({
    required String message,
    required List<String>? details,
  }) {
    _delegate.showSuccessSnackBar(message: message, details: details);
  }

  @override
  void showWarningSnackBar({
    required String message,
    required List<String>? details,
  }) {
    _delegate.showWarningSnackBar(message: message, details: details);
  }

  @override
  void showErrorSnackBar({
    required String message,
    required List<String>? details,
  }) {
    _delegate.showErrorSnackBar(message: message, details: details);
  }

  @override
  void showToast({
    required String message,
    IconData? icon,
    ToastTone tone = ToastTone.info,
    Duration duration = const Duration(seconds: 2),
  }) {
    _delegate.showToast(
      message: message,
      icon: icon,
      tone: tone,
      duration: duration,
    );
  }
}
