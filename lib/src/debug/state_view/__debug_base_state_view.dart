import 'package:flutter/material.dart';

import '../../core/widgets/__widgets.dart';

import 'dart:math' as math;
import 'package:flutter/services.dart';

abstract class DebugBaseStateView extends StatelessWidget {
  const DebugBaseStateView({super.key});

  /// Builds the outer state container with optional title, vertical scrollbar,
  /// keyboard arrow scrolling, and responsive multi-box layout ([boxes]).
  Widget buildResponsiveStateContainer({
    required BuildContext context,
    required String title,
    required bool showTitle,
    required bool vertical,
    required List<Widget> boxes,
    double minBoxWidth = 200,
    bool? autofocus,
  }) {
    return _ScrollableStateContainer(
      title: title,
      showTitle: showTitle,
      // Auto-focus when presented standalone inside a dialog (where showTitle is false).
      autofocus: autofocus ?? !showTitle,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final int boxCount = boxes.length;
          final double maxWidth = constraints.constrainWidth();

          if (vertical || boxCount <= 1) {
            return buildWithColumn(boxes);
          }

          if (boxCount == 2) {
            return maxWidth > 2 * minBoxWidth
                ? buildWithTableContainer(boxes)
                : buildWithColumn(boxes);
          }

          if (boxCount == 3) {
            if (maxWidth > 3 * minBoxWidth) {
              return buildWithTableContainer(boxes);
            } else if (maxWidth > 2 * minBoxWidth) {
              return buildWithColumnAndTableContainer(boxes);
            }
            return buildWithColumn(boxes);
          }

          // 4 or more boxes: single row if wide enough, 2-column grid on medium width, else column.
          if (maxWidth > boxCount * minBoxWidth) {
            return buildWithTableContainer(boxes);
          } else if (maxWidth > 2 * minBoxWidth) {
            return _buildTwoColumnGrid(boxes);
          }
          return buildWithColumn(boxes);
        },
      ),
    );
  }

  Widget _buildTwoColumnGrid(List<Widget> children) {
    final List<Widget> rows = [];
    for (int i = 0; i < children.length; i += 2) {
      if (i + 1 < children.length) {
        rows.add(
          TableContainer(
            flexes: const [1, 1],
            padding: EdgeInsets.zero,
            widgets: [children[i], children[i + 1]],
          ),
        );
      } else {
        rows.add(children[i]);
      }
    }
    return buildWithColumn(rows);
  }

  Widget buildWithColumn(List<Widget> children) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children.length <= 1
          ? children
          : (children
              .expand(
                (w) => [w, const SizedBox(height: 5)],
              )
              .toList()
            ..removeLast()),
    );
  }

  Widget buildWithTableContainer(List<Widget> children) {
    return TableContainer(
      flexes: children.map((child) => 1.0).toList(),
      padding: EdgeInsets.zero,
      widgets: children,
    );
  }

  Widget buildWithColumnAndTableContainer(List<Widget> children) {
    assert(children.length == 3);
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TableContainer(
          flexes: const [1, 1],
          padding: EdgeInsets.zero,
          widgets: [children[0], children[1]],
        ),
        const SizedBox(height: 5),
        children[2],
      ],
    );
  }
}

/// Manages a dedicated [ScrollController] and [FocusNode] so the vertical
/// [Scrollbar] supports both mouse drag and keyboard navigation (`ArrowUp`,
/// `ArrowDown`, `PageUp`, `PageDown`, `Home`, `End`).
class _ScrollableStateContainer extends StatefulWidget {
  final String title;
  final bool showTitle;
  final bool autofocus;
  final Widget child;

  const _ScrollableStateContainer({
    required this.title,
    required this.showTitle,
    required this.autofocus,
    required this.child,
  });

  @override
  State<_ScrollableStateContainer> createState() =>
      _ScrollableStateContainerState();
}

class _ScrollableStateContainerState extends State<_ScrollableStateContainer> {
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode(debugLabel: 'DebugStateScrollFocus');

  static const double _arrowScrollStep = 44.0;

  @override
  void dispose() {
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollBy(double delta) {
    if (!_scrollController.hasClients) return;
    final ScrollPosition position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;

    final double target = (position.pixels + delta).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (target == position.pixels) return;

    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
    );
  }

  void _scrollTo(double offset) {
    if (!_scrollController.hasClients) return;
    final ScrollPosition position = _scrollController.position;
    if (position.maxScrollExtent <= 0) return;

    final double target = offset.clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
    );
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }

    if (!_scrollController.hasClients) {
      return KeyEventResult.ignored;
    }

    final ScrollPosition position = _scrollController.position;
    final LogicalKeyboardKey key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowDown) {
      _scrollBy(_arrowScrollStep);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.arrowUp) {
      _scrollBy(-_arrowScrollStep);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.pageDown) {
      final double pageStep =
          math.max(120.0, position.viewportDimension * 0.85);
      _scrollBy(pageStep);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.pageUp) {
      final double pageStep =
          math.max(120.0, position.viewportDimension * 0.85);
      _scrollBy(-pageStep);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.home) {
      _scrollTo(position.minScrollExtent);
      return KeyEventResult.handled;
    }

    if (key == LogicalKeyboardKey.end) {
      _scrollTo(position.maxScrollExtent);
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return Focus(
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          if (!_focusNode.hasFocus) {
            _focusNode.requestFocus();
          }
        },
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: colorScheme.primary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.2),
              width: 0.5,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showTitle) ...[
                Text(
                  widget.title,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorScheme.primary,
                    fontSize: 12,
                  ),
                ),
                const Divider(height: 10),
              ],
              Flexible(
                fit: FlexFit.loose,
                child: Scrollbar(
                  controller: _scrollController,
                  thumbVisibility: true,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.only(right: 6),
                    child: widget.child,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
