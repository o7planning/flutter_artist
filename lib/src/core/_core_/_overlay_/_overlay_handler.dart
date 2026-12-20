part of '../core.dart';

/// Mutable handle controlling the lifetime, visual phase, and optional
/// clickable cutout region of a root overlay shield.
abstract interface class FlutterArtistOverlayHandle {
  /// Whether this overlay entry is still active on the root overlay.
  bool get isActive;

  /// Whether a clickable cutout region is currently enabled on this handle.
  bool get hasCutout;

  /// Updates visual properties in place without tearing down or reinserting
  /// the underlying [OverlayEntry] (preventing 1-frame gaps and progress jumps).
  void update({
    double? opacity,
    bool? showLoadingIndicator,
    bool? subtleIndicator,
    OverlayCursorStyle? cursorStyle,
    Duration? scrimDelay,
    Duration? indicatorDelay,
    EdgeInsets? cutoutPadding,
    double? cutoutBorderRadius,
  });

  /// Enables or redirects the clickable/unmasked cutout hole dynamically.
  void setCutout(Rect? Function() resolveAllowedGlobalRect, {
    EdgeInsets? padding,
    double? borderRadius,
  });

  /// Seals the cutout hole immediately so the shield blocks the entire screen.
  void sealCutout();

  /// Triggers a repaint of the cutout scrim if the target widget scrolled or
  /// resized without changing handle state.
  void notifyCutoutMoved();

  /// Idempotently removes this overlay entry from the root overlay.
  void remove();
}
