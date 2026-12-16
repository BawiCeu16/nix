import 'dart:ui' show lerpDouble;
import 'package:material_ui/material_ui.dart';
import 'package:nix/core/motion.dart';

/// A Material 3 Expressive button that animates its scale and border radius with Motor springs.
class ExpressiveButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const ExpressiveButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 24.0, vertical: 14.0),
  });

  @override
  State<ExpressiveButton> createState() => _ExpressiveButtonState();
}

class _ExpressiveButtonState extends State<ExpressiveButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;

    return SingleMotionBuilder(
      value: _isPressed ? 1.0 : 0.0,
      motion: NixSprings.buttonPress,
      builder: (context, pressT, child) {
        final double clampedT = pressT.clamp(0.0, 1.0);
        final double scale = lerpDouble(1.0, 0.95, pressT)!;
        final double radius = lerpDouble(100.0, 15.0, clampedT)!;

        return Transform.scale(
          scale: scale,
          child: Container(
            decoration: BoxDecoration(
              color: enabled
                  ? colorScheme.primary
                  : colorScheme.onSurface.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(radius),
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onPressed,
          onHighlightChanged: (isHighlighted) {
            if (enabled) {
              setState(() {
                _isPressed = isHighlighted;
              });
            }
          },
          child: Padding(
            padding: widget.padding,
            child: IconTheme(
              data: IconThemeData(
                color: enabled
                    ? colorScheme.onPrimary
                    : colorScheme.onPrimaryContainer.withValues(alpha: 0.38),
              ),
              child: DefaultTextStyle(
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  color: enabled
                      ? colorScheme.onPrimary
                      : colorScheme.onPrimaryContainer.withValues(alpha: 0.38),
                  fontWeight: FontWeight.w600,
                ),
                child: Center(
                  widthFactor: 1.0,
                  heightFactor: 1.0,
                  child: widget.child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
