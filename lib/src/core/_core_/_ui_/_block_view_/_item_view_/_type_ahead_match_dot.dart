part of '../../../core.dart';

/// Animated top-right indicator dot that plays a 1-second two-wave arrival
/// pulse when mounted on the newly matched item, then settles into a steady dot.
class _TypeAheadMatchDot extends StatefulWidget {
  final Color dotColor;
  final Color borderColor;
  final double dotSize;

  const _TypeAheadMatchDot({
    super.key,
    required this.dotColor,
    required this.borderColor,
    required this.dotSize,
  });

  @override
  State<_TypeAheadMatchDot> createState() => _TypeAheadMatchDotState();
}

class _TypeAheadMatchDotState extends State<_TypeAheadMatchDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double size = widget.dotSize;

    final Widget coreDot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: widget.dotColor,
        shape: BoxShape.circle,
        border: Border.all(
          color: widget.borderColor,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 3,
            offset: const Offset(0, 1),
          ),
        ],
      ),
    );

    return AnimatedBuilder(
      animation: _controller,
      child: coreDot,
      builder: (BuildContext context, Widget? child) {
        final double t = _controller.value;
        if (t >= 1.0) {
          return child!;
        }

        // Two consecutive 500ms radar waves over the 1-second arrival cycle.
        final double waveT = Curves.easeOutCubic.transform((t * 2.0) % 1.0);
        final double haloScale = 1.0 + waveT * 1.8;
        final double haloOpacity = (1.0 - waveT) * 0.55;

        // Subtle core dot bounce on each wave.
        final double coreScale = 1.0 + math.sin(waveT * math.pi) * 0.28;

        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: haloScale,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.dotColor.withValues(alpha: haloOpacity),
                  ),
                ),
              ),
              Transform.scale(
                scale: coreScale,
                child: child,
              ),
            ],
          ),
        );
      },
    );
  }
}
