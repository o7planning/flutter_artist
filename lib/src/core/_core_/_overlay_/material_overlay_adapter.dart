part of '../core.dart';

/// The default concrete implementation of [FlutterArtistOverlayAdapter].
///
/// Renders full-width [SnackBar]-style notices (with optional expandable details),
/// compact non-interactive pill toasts, and focus-safe loading shields directly on
/// the rootmost [Overlay] so they remain visible above modal dialogs.
///
/// All colors are resolved dynamically inside each [OverlayEntry] builder using
/// the active [ThemeData] and [ColorScheme], adjusting semantic shades for light
/// and dark backgrounds (including inverted `SnackBar` surfaces).
class MaterialFlutterArtistOverlayAdapter
    implements FlutterArtistOverlayAdapter {
  static OverlayEntry? _activeFeedbackEntry;
  static bool _isFeedbackInserted = false;
  static Timer? _feedbackTimer;

  int _activeFullOverlayCount = 0;
  int _activeCutoutOverlayCount = 0;

  @override
  bool get isOverlayOpen => _activeFullOverlayCount > 0;

  @override
  bool get isCutoutOverlayOpen => _activeCutoutOverlayCount > 0;

  @override
  bool get isAnyOverlayOpen =>
      _activeFullOverlayCount > 0 || _activeCutoutOverlayCount > 0;

  /// Instantiates the standard, out-of-the-box operational overlay adapter.
  MaterialFlutterArtistOverlayAdapter();

  /// Moves the currently visible snackbar or toast back to the top of the root
  /// [Overlay].
  ///
  /// Call this from a [NavigatorObserver] (for example inside `didPush`) so a
  /// notification shown right before a dialog opens remains above the new dialog.
  static void bringFeedbackToFront() {
    final OverlayEntry? entry = _activeFeedbackEntry;
    if (entry == null || !_isFeedbackInserted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!identical(_activeFeedbackEntry, entry) || !_isFeedbackInserted) {
        return;
      }
      final OverlayState? overlayState = _resolveRootOverlayState();
      if (overlayState == null || !overlayState.mounted) return;

      entry.remove();
      overlayState.insert(entry);
    });
  }

  @override
  void closeAllDialogs() {
    final nav = FlutterArtistCore.navigatorKey.currentState;
    nav?.popUntil((route) => route is PageRoute);
  }

  // ---------------------------------------------------------------------------
  // SnackBars (full-width bottom bar with optional expandable details)
  // ---------------------------------------------------------------------------

  @override
  void showInfoSnackBar({
    required String message,
    required List<String>? details,
  }) {
    _showSnackBar(
      message: message,
      details: details,
      iconData: Icons.info_outline,
      tone: ToastTone.info,
    );
  }

  @override
  void showSuccessSnackBar({
    required String message,
    required List<String>? details,
  }) {
    _showSnackBar(
      message: message,
      details: details,
      iconData: Icons.check_circle_outline,
      tone: ToastTone.success,
    );
  }

  @override
  void showWarningSnackBar({
    required String message,
    required List<String>? details,
  }) {
    _showSnackBar(
      message: message,
      details: details,
      iconData: Icons.warning_amber,
      tone: ToastTone.warning,
    );
  }

  @override
  void showErrorSnackBar({
    required String message,
    required List<String>? details,
  }) {
    _showSnackBar(
      message: message,
      details: details,
      iconData: Icons.error_outline,
      tone: ToastTone.error,
    );
  }

  // ---------------------------------------------------------------------------
  // Toasts (compact, non-interactive pill confirmation)
  // ---------------------------------------------------------------------------

  @override
  void showToast({
    required String message,
    IconData? icon,
    ToastTone tone = ToastTone.info,
    Duration duration = const Duration(seconds: 2),
  }) {
    final OverlayState? overlayState = _resolveRootOverlayState();
    if (overlayState == null) return;

    _clearActiveFeedback();

    final newEntry = OverlayEntry(
      builder: (BuildContext context) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme colorScheme = theme.colorScheme;
        final MediaQueryData mediaQuery = MediaQuery.of(context);
        final ({Color background, Color foreground}) colors =
            _resolveToastColors(theme, tone);

        return Positioned(
          bottom: mediaQuery.viewInsets.bottom + mediaQuery.padding.bottom + 16,
          left: 0,
          right: 0,
          child: ExcludeFocus(
            excluding: true,
            child: IgnorePointer(
              ignoring: true,
              child: Material(
                type: MaterialType.transparency,
                child: Center(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.symmetric(
                      vertical: 10,
                      horizontal: 20,
                    ),
                    decoration: BoxDecoration(
                      color: colors.background,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withValues(alpha: 0.26),
                          blurRadius: 6,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: colors.foreground, size: 18),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(
                            message,
                            style: TextStyle(
                              color: colors.foreground,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlayState.insert(newEntry);
    _activeFeedbackEntry = newEntry;
    _isFeedbackInserted = true;

    _feedbackTimer = Timer(duration, () {
      if (identical(_activeFeedbackEntry, newEntry)) {
        _clearActiveFeedback();
      }
    });
  }

  // ---------------------------------------------------------------------------
  // Internal helpers
  // ---------------------------------------------------------------------------

  static ({Color background, Color foreground}) _resolveToastColors(
    ThemeData theme,
    ToastTone tone,
  ) {
    final ColorScheme colorScheme = theme.colorScheme;
    final bool isDark = theme.brightness == Brightness.dark;

    return switch (tone) {
      ToastTone.info => isDark
          ? (background: Colors.blue.shade300, foreground: Colors.black87)
          : (background: Colors.blue.shade700, foreground: Colors.white),
      ToastTone.success => (
          background: colorScheme.primary,
          foreground: colorScheme.onPrimary,
        ),
      ToastTone.warning => isDark
          ? (background: Colors.amber.shade300, foreground: Colors.black87)
          : (background: Colors.amber.shade700, foreground: Colors.black87),
      ToastTone.error => (
          background: colorScheme.error,
          foreground: colorScheme.onError,
        ),
    };
  }

  /// Resolves high-contrast semantic icon colors against the actual brightness
  /// of `colorScheme.inverseSurface` (which is dark in light mode and light in
  /// dark mode under default Material 3 schemes).
  static Color _resolveSnackBarIconColor(
    ColorScheme colorScheme,
    ToastTone tone,
  ) {
    final bool isDarkSurface =
        ThemeData.estimateBrightnessForColor(colorScheme.inverseSurface) ==
            Brightness.dark;

    return switch (tone) {
      ToastTone.info =>
        isDarkSurface ? Colors.lightBlue.shade300 : Colors.blue.shade700,
      ToastTone.success =>
        isDarkSurface ? Colors.lightGreen.shade300 : Colors.green.shade700,
      ToastTone.warning =>
        isDarkSurface ? Colors.amber.shade300 : Colors.orange.shade800,
      ToastTone.error =>
        isDarkSurface ? Colors.red.shade300 : Colors.red.shade700,
    };
  }

  static void _clearActiveFeedback() {
    _feedbackTimer?.cancel();
    _feedbackTimer = null;
    final OverlayEntry? entry = _activeFeedbackEntry;
    final bool wasInserted = _isFeedbackInserted;
    _activeFeedbackEntry = null;
    _isFeedbackInserted = false;
    if (entry != null && wasInserted) {
      entry.remove();
    }
  }

  void _showSnackBar({
    required String message,
    required List<String>? details,
    required IconData iconData,
    required ToastTone tone,
    Duration duration = const Duration(seconds: 4),
  }) {
    final OverlayState? overlayState = _resolveRootOverlayState();
    if (overlayState == null) return;

    _clearActiveFeedback();

    final newEntry = OverlayEntry(
      builder: (BuildContext context) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme colorScheme = theme.colorScheme;
        final MediaQueryData mediaQuery = MediaQuery.of(context);
        final bool hasDetails = details != null && details.isNotEmpty;
        final Color iconColor = _resolveSnackBarIconColor(colorScheme, tone);

        return Positioned(
          bottom: mediaQuery.viewInsets.bottom + mediaQuery.padding.bottom,
          left: 0,
          right: 0,
          child: ExcludeFocus(
            excluding: true,
            child: TextFieldTapRegion(
              child: Material(
                elevation: 6,
                color: colorScheme.inverseSurface.withValues(alpha: 0.98),
                child: Theme(
                  data: theme.copyWith(
                    dividerColor: Colors.transparent,
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                  ),
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    initiallyExpanded: true,
                    tilePadding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                    minTileHeight: 32,
                    iconColor: colorScheme.onInverseSurface,
                    collapsedIconColor: colorScheme.onInverseSurface,
                    leading: Icon(iconData, color: iconColor),
                    title: Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        message,
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onInverseSurface,
                          height: 1.3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    childrenPadding: EdgeInsets.zero,
                    children: !hasDetails
                        ? []
                        : [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                              child: Column(
                                children: details
                                    .map(
                                      (d) => Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 2,
                                              ),
                                              child: Icon(
                                                Icons.arrow_right,
                                                color: colorScheme
                                                    .onInverseSurface
                                                    .withValues(alpha: 0.85),
                                                size: 14,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            Expanded(
                                              child: Text(
                                                d,
                                                style: TextStyle(
                                                  color: colorScheme
                                                      .onInverseSurface
                                                      .withValues(alpha: 0.85),
                                                  fontSize: 12,
                                                  height: 1.3,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlayState.insert(newEntry);
    _activeFeedbackEntry = newEntry;
    _isFeedbackInserted = true;

    _feedbackTimer = Timer(duration, () {
      if (identical(_activeFeedbackEntry, newEntry)) {
        _clearActiveFeedback();
      }
    });
  }

  void _updateOverlayCount({required bool isCutout, required int delta}) {
    if (isCutout) {
      _activeCutoutOverlayCount = (_activeCutoutOverlayCount + delta).clamp(
        0,
        1 << 30,
      );
    } else {
      _activeFullOverlayCount = (_activeFullOverlayCount + delta).clamp(
        0,
        1 << 30,
      );
    }
  }

  void _switchOverlayBucket({required bool wasCutout, required bool isCutout}) {
    if (wasCutout == isCutout) return;
    _updateOverlayCount(isCutout: wasCutout, delta: -1);
    _updateOverlayCount(isCutout: isCutout, delta: 1);
  }

  static OverlayState? _resolveRootOverlayState() {
    final NavigatorState? navState =
        FlutterArtistCore.navigatorKey.currentState;
    final OverlayState? navOverlay = navState?.overlay;
    if (navOverlay != null && navOverlay.mounted) {
      final OverlayState? rootOverlay = Overlay.maybeOf(
        navOverlay.context,
        rootOverlay: true,
      );
      if (rootOverlay != null && rootOverlay.mounted) {
        return rootOverlay;
      }
      return navOverlay;
    }

    final BuildContext? ctx = FlutterArtistCore.navigatorKey.currentContext;
    if (ctx != null && ctx.mounted) {
      return Overlay.maybeOf(ctx, rootOverlay: true);
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Overlay shields (full-screen & cutout / OverlayX)
  // ---------------------------------------------------------------------------

  @override
  FlutterArtistOverlayHandle showOverlay({
    double opacity = FlutterArtistOverlayAdapter.defaultScrimOpacity,
    bool showLoadingIndicator = true,
    bool subtleIndicator = false,
    OverlayCursorStyle? cursorStyle,
    Duration scrimDelay = const Duration(milliseconds: 120),
    Duration indicatorDelay = Duration.zero,
    Rect? Function()? resolveAllowedGlobalRect,
    EdgeInsets cutoutPadding = const EdgeInsets.all(2),
    double cutoutBorderRadius = 6,
  }) {
    final OverlayState? overlayState = _resolveRootOverlayState();
    if (overlayState == null) {
      return const _NoopOverlayHandle();
    }

    final OverlayCursorStyle resolvedCursorStyle =
        cursorStyle ?? FlutterArtist.appConfig.overlayCursorConfig.activeCursor;
    final bool startsWithCutout = resolveAllowedGlobalRect != null;
    final ValueNotifier<_OverlayLayerState> stateNotifier =
        ValueNotifier<_OverlayLayerState>(
      _OverlayLayerState(
        opacity: opacity,
        showLoadingIndicator: showLoadingIndicator,
        subtleIndicator: subtleIndicator,
        cursorStyle: resolvedCursorStyle,
        scrimDelay: scrimDelay,
        indicatorDelay: indicatorDelay,
        resolveAllowedGlobalRect: resolveAllowedGlobalRect,
        cutoutPadding: cutoutPadding,
        cutoutBorderRadius: cutoutBorderRadius,
      ),
    );
    final _CutoutRepaintNotifier cutoutRepaint = _CutoutRepaintNotifier();

    final OverlayEntry entry = OverlayEntry(
      builder: (BuildContext context) {
        return _FaOverlayView(
          stateListenable: stateNotifier,
          cutoutRepaint: cutoutRepaint,
        );
      },
    );

    overlayState.insert(entry);
    _updateOverlayCount(isCutout: startsWithCutout, delta: 1);

    return _MaterialOverlayHandle(
      entry: entry,
      stateNotifier: stateNotifier,
      cutoutRepaint: cutoutRepaint,
      hasCutout: startsWithCutout,
      onCountDelta: _updateOverlayCount,
      onCutoutModeChanged: _switchOverlayBucket,
    );
  }

  @override
  Future<dynamic> runWithOverlay({
    double opacity = FlutterArtistOverlayAdapter.defaultScrimOpacity,
    bool showLoadingIndicator = true,
    bool subtleIndicator = false,
    OverlayCursorStyle? cursorStyle,
    Duration scrimDelay = const Duration(milliseconds: 120),
    Duration indicatorDelay = Duration.zero,
    required Future<dynamic> Function() asyncFunction,
  }) async {
    final FlutterArtistOverlayHandle handle = showOverlay(
      opacity: opacity,
      showLoadingIndicator: showLoadingIndicator,
      subtleIndicator: subtleIndicator,
      cursorStyle: cursorStyle,
      scrimDelay: scrimDelay,
      indicatorDelay: indicatorDelay,
    );
    try {
      return await asyncFunction();
    } finally {
      handle.remove();
    }
  }
}
