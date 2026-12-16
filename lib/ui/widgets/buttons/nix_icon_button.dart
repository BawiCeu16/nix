import 'dart:ui' show lerpDouble;
import 'package:material_ui/material_ui.dart';
import 'package:nix/core/motion.dart';

/// A reusable icon button that matches the Nix app's expressive design language.
/// Features Motor spring scale-down animation on press and a circular shape.
class NixIconButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget icon;
  final double size;
  final Color? backgroundColor;
  final Color? iconColor;
  final String? tooltip;

  const NixIconButton({
    super.key,
    required this.onPressed,
    required this.icon,
    this.size = 48.0,
    this.backgroundColor,
    this.iconColor,
    this.tooltip,
  });

  @override
  State<NixIconButton> createState() => _NixIconButtonState();
}

class _NixIconButtonState extends State<NixIconButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;

    return Tooltip(
      message: widget.tooltip ?? '',
      child: SingleMotionBuilder(
        value: _isPressed ? 1.0 : 0.0,
        motion: NixSprings.buttonPress,
        builder: (context, pressT, child) {
          final double shadowAlpha = (0.1 * (1.0 - pressT.clamp(0.0, 1.0)));
          return Transform.scale(
            scale: lerpDouble(1.0, 0.90, pressT)!,
            child: Container(
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                color:
                    widget.backgroundColor ??
                    (enabled
                        ? colorScheme.primaryContainer
                        : colorScheme.onSurface.withValues(alpha: 0.12)),
                shape: BoxShape.circle,
                boxShadow: shadowAlpha <= 0.002
                    ? []
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: shadowAlpha),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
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
            enableFeedback: false,
            onHighlightChanged: (isHighlighted) {
              if (enabled) {
                setState(() {
                  _isPressed = isHighlighted;
                });
              }
            },
            child: Center(
              child: IconTheme(
                data: IconThemeData(
                    color:
                        widget.iconColor ??
                        (enabled
                            ? colorScheme.onPrimaryContainer
                            : colorScheme.onSurface.withValues(alpha: 0.38)),
                    size: widget.size * 0.5,
                  ),
                  child: widget.icon,
                ),
              ),
            ),
          ),
        ),
      );
  }
}
