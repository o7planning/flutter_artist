part of '../__quick.dart';

/// Small keycap indicator mimicking a physical keyboard key.
class _KeycapBadge extends StatelessWidget {
  final String digit;
  final bool isHighlighted;

  const _KeycapBadge({
    required this.digit,
    required this.isHighlighted,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme
        .of(context)
        .colorScheme;

    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isHighlighted
            ? colorScheme.primary
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color:
          isHighlighted ? colorScheme.primary : colorScheme.outlineVariant,
          width: 1,
        ),
      ),
      child: Text(
        digit,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          fontFamily: 'monospace',
          height: 1.0,
          color: isHighlighted
              ? colorScheme.onPrimary
              : colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
