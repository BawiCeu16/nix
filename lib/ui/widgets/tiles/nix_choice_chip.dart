import 'dart:ui' show lerpDouble;
import 'package:material_ui/material_ui.dart';
import 'package:nix/core/motion.dart';

class NixChoiceChip<T> extends StatefulWidget {
  final String label;
  final T value;
  final T groupValue;
  final ValueChanged<T> onChanged;
  final bool isFirst;
  final bool isLast;

  const NixChoiceChip({
    super.key,
    required this.label,
    required this.value,
    required this.groupValue,
    required this.onChanged,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  State<NixChoiceChip<T>> createState() => _NixChoiceChipState<T>();
}

class _NixChoiceChipState<T> extends State<NixChoiceChip<T>> {
  bool _isPressed = false;

  void _setPressed(bool pressed) {
    if (_isPressed != pressed && mounted) {
      setState(() => _isPressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSelected = widget.value == widget.groupValue;
    final colorScheme = Theme.of(context).colorScheme;

    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      onTap: () => widget.onChanged(widget.value),
      child: SingleMotionBuilder(
        value: _isPressed ? 1.0 : 0.0,
        motion: NixSprings.buttonPress,
        builder: (context, pressT, child) {
          return Transform.scale(
            scale: lerpDouble(1.0, 0.96, pressT)!,
            child: child,
          );
        },
        child: SingleMotionBuilder(
          value: isSelected ? 1.0 : 0.0,
          motion: NixSprings.choiceChip,
          builder: (context, selT, _) {
            final double clampedT = selT.clamp(0.0, 1.0);
            final double leftR = widget.isFirst
                ? 100.0
                : lerpDouble(5.0, 100.0, clampedT)!;
            final double rightR = widget.isLast
                ? 100.0
                : lerpDouble(5.0, 100.0, clampedT)!;
            final Color bg = Color.lerp(
              colorScheme.surfaceContainerHigh,
              colorScheme.primary,
              clampedT,
            )!;
            final Color fg = Color.lerp(
              colorScheme.onSurfaceVariant,
              colorScheme.onPrimary,
              clampedT,
            )!;

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(leftR),
                  bottomLeft: Radius.circular(leftR),
                  topRight: Radius.circular(rightR),
                  bottomRight: Radius.circular(rightR),
                ),
              ),
              child: Center(
                child: Text(
                  widget.label,
                  style: TextStyle(
                    color: fg,
                    fontWeight: clampedT >= 0.5
                        ? FontWeight.bold
                        : FontWeight.w500,
                    fontSize: 13,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
