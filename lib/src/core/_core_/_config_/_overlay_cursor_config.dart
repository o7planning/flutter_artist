part of '../core.dart';

/// Base contract defining cross-platform, stable pointer visuals rendered
/// by FlutterArtist's built-in blocking overlay shield.
///
/// Deliberately excludes web-only CSS `url(...)` cursors and fully hidden
/// (`SystemMouseCursors.none`) software pointers so interaction stays reliable
/// across Web, macOS, Windows, and Linux.
sealed class OverlayCursorStyle {
  const OverlayCursorStyle();

  /// Native OS cursor displayed at zero frame latency.
  MouseCursor get baseCursor;

  /// Whether this style renders an additional Flutter widget offset beside
  /// the native pointer when using a mouse.
  bool get hasFollower => false;

  /// Uses a native OS cursor directly (e.g., [SystemMouseCursors.progress],
  /// [SystemMouseCursors.wait], or [SystemMouseCursors.basic]).
  const factory OverlayCursorStyle.system({
    MouseCursor cursor,
  }) = SystemOverlayCursor;

  /// Keeps a native OS cursor visible while attaching a theme-aware mini
  /// spinner offset beside the pointer on desktop/web mice.
  const factory OverlayCursorStyle.spinner({
    MouseCursor baseCursor,
    double size,
    double strokeWidth,
    Color? color,
    Color? trackColor,
    Offset offset,
  }) = SpinnerFollowerOverlayCursor;

  /// Keeps a native OS cursor visible while attaching a custom Flutter widget
  /// offset beside the pointer on desktop/web mice.
  const factory OverlayCursorStyle.customFollower({
    MouseCursor baseCursor,
    Size estimatedSize,
    Offset offset,
    required WidgetBuilder builder,
  }) = CustomFollowerOverlayCursor;
}

/// Renders only a native OS [MouseCursor].
final class SystemOverlayCursor extends OverlayCursorStyle {
  final MouseCursor cursor;

  const SystemOverlayCursor({
    this.cursor = SystemMouseCursors.progress,
  }) : assert(
          !identical(cursor, SystemMouseCursors.none),
          'SystemMouseCursors.none is disallowed for stability; keep a native cursor visible.',
        );

  @override
  MouseCursor get baseCursor => cursor;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SystemOverlayCursor && other.cursor == cursor);

  @override
  int get hashCode => cursor.hashCode;
}

/// Keeps [baseCursor] visible and paints a compact [CircularProgressIndicator]
/// offset beside the pointer on mouse devices.
final class SpinnerFollowerOverlayCursor extends OverlayCursorStyle {
  @override
  final MouseCursor baseCursor;

  /// Logical diameter of the mini spinner (recommended: 10–18 px).
  final double size;

  /// Stroke width of the circular indicator arc.
  final double strokeWidth;

  /// Custom spinner arc color. Defaults dynamically to [ColorScheme.primary].
  final Color? color;

  /// Optional track color behind the spinner arc.
  final Color? trackColor;

  /// Offset from the native pointer hotspot.
  final Offset offset;

  const SpinnerFollowerOverlayCursor({
    this.baseCursor = SystemMouseCursors.basic,
    this.size = 14.0,
    this.strokeWidth = 2.0,
    this.color,
    this.trackColor,
    this.offset = const Offset(12, 12),
  })  : assert(
          !identical(baseCursor, SystemMouseCursors.none),
          'SystemMouseCursors.none is disallowed for stability; keep a native cursor visible.',
        ),
        assert(size > 0 && size <= 36, 'size must be between 0 and 36.'),
        assert(strokeWidth > 0, 'strokeWidth must be positive.');

  @override
  bool get hasFollower => true;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpinnerFollowerOverlayCursor &&
          other.baseCursor == baseCursor &&
          other.size == size &&
          other.strokeWidth == strokeWidth &&
          other.color == color &&
          other.trackColor == trackColor &&
          other.offset == offset);

  @override
  int get hashCode =>
      Object.hash(baseCursor, size, strokeWidth, color, trackColor, offset);
}

/// Keeps [baseCursor] visible and renders a custom widget offset beside the
/// pointer on mouse devices.
final class CustomFollowerOverlayCursor extends OverlayCursorStyle {
  @override
  final MouseCursor baseCursor;

  /// Approximate rendered size used to flip the widget away from viewport edges.
  final Size estimatedSize;

  /// Offset from the native pointer hotspot.
  final Offset offset;

  /// Builds the follower widget dynamically inside the root overlay's [Theme].
  final WidgetBuilder builder;

  const CustomFollowerOverlayCursor({
    this.baseCursor = SystemMouseCursors.basic,
    this.estimatedSize = const Size(24, 24),
    this.offset = const Offset(12, 12),
    required this.builder,
  }) : assert(
          !identical(baseCursor, SystemMouseCursors.none),
          'SystemMouseCursors.none is disallowed for stability; keep a native cursor visible.',
        );

  @override
  bool get hasFollower => true;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomFollowerOverlayCursor &&
          other.baseCursor == baseCursor &&
          other.estimatedSize == estimatedSize &&
          other.offset == offset &&
          other.builder == builder);

  @override
  int get hashCode => Object.hash(baseCursor, estimatedSize, offset, builder);
}

/// Configures cursor visuals across both blocking phases of FlutterArtist's
/// built-in overlay shield.
class OverlayCursorConfig {
  /// Cursor displayed during the 350ms `FilterPanel` text debounce wait
  /// (`OverlayX` subtle phase).
  final OverlayCursorStyle debounceCursor;

  /// Cursor displayed while an operation is actively executing (full blocking
  /// overlay or `OverlayX` active phase).
  final OverlayCursorStyle activeCursor;

  const OverlayCursorConfig({
    this.debounceCursor = const SystemOverlayCursor(
      cursor: SystemMouseCursors.basic,
    ),
    this.activeCursor = const SystemOverlayCursor(
      cursor: SystemMouseCursors.progress,
    ),
  });

  /// Native OS cursors only (`basic` during debounce, `progress` while active).
  const OverlayCursorConfig.system()
      : debounceCursor = const SystemOverlayCursor(
          cursor: SystemMouseCursors.basic,
        ),
        activeCursor = const SystemOverlayCursor(
          cursor: SystemMouseCursors.progress,
        );

  /// Native OS `wait` cursor during active execution.
  const OverlayCursorConfig.wait()
      : debounceCursor = const SystemOverlayCursor(
          cursor: SystemMouseCursors.basic,
        ),
        activeCursor = const SystemOverlayCursor(
          cursor: SystemMouseCursors.wait,
        );

  /// Default mini-spinner preset usable as a compile-time `const`
  /// (`basic` during debounce, default [SpinnerFollowerOverlayCursor] while active).
  const OverlayCursorConfig.defaultSpinner()
      : debounceCursor = const SystemOverlayCursor(
          cursor: SystemMouseCursors.basic,
        ),
        activeCursor = const SpinnerFollowerOverlayCursor();

  /// Keeps the native arrow visible and attaches a theme-aware mini spinner
  /// beside the pointer while operations run.
  ///
  /// Non-`const` because Dart forbids forwarding constructor parameters into
  /// nested `const` constructor calls inside an initializer list.
  OverlayCursorConfig.spinner({
    double size = 14.0,
    double strokeWidth = 2.0,
    Color? color,
    Color? trackColor,
    Offset offset = const Offset(12, 12),
    bool showDuringDebounce = false,
  })  : debounceCursor = showDuringDebounce
            ? SpinnerFollowerOverlayCursor(
                size: size,
                strokeWidth: strokeWidth,
                color: color,
                trackColor: trackColor,
                offset: offset,
              )
            : const SystemOverlayCursor(
                cursor: SystemMouseCursors.basic,
              ),
        activeCursor = SpinnerFollowerOverlayCursor(
          size: size,
          strokeWidth: strokeWidth,
          color: color,
          trackColor: trackColor,
          offset: offset,
        );

  OverlayCursorConfig copyWith({
    OverlayCursorStyle? debounceCursor,
    OverlayCursorStyle? activeCursor,
  }) {
    return OverlayCursorConfig(
      debounceCursor: debounceCursor ?? this.debounceCursor,
      activeCursor: activeCursor ?? this.activeCursor,
    );
  }
}
