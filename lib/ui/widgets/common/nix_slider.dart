import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:nix/core/motion.dart';

/// A premium, bespoke slider widget for Nix music player.
/// Used for both Sleep Timer and Playback Speed to ensure visual consistency.
class NixSlider extends StatefulWidget {
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final String label;

  const NixSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.min = 0.0,
    this.max = 1.0,
    this.divisions,
  });

  @override
  State<NixSlider> createState() => _NixSliderState();
}

class _NixSliderState extends State<NixSlider> {
  final TextPainter _cachedLabelPainter = TextPainter(
    textDirection: TextDirection.ltr,
  );
  String? _lastLabel;
  Color? _lastTextColor;

  void _ensureLabelLayout(Color textColor) {
    if (_lastLabel == widget.label && _lastTextColor == textColor) return;
    _lastLabel = widget.label;
    _lastTextColor = textColor;
    _cachedLabelPainter.text = TextSpan(
      text: widget.label,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
    );
    _cachedLabelPainter.layout();
  }

  @override
  void dispose() {
    _cachedLabelPainter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    _ensureLabelLayout(colorScheme.onPrimary);

    return SingleMotionBuilder(
      value: widget.value,
      motion: NixSprings.smooth,
      builder: (context, animatedValue, child) {
        return SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 2.5,
            thumbShape: _NixThumbShape(
              labelPainter: _cachedLabelPainter,
              color: colorScheme.primary,
            ),
            overlayShape: SliderComponentShape.noOverlay,
            activeTrackColor: colorScheme.primary,
            inactiveTrackColor: colorScheme.primary.withValues(alpha: 0.15),
            overlayColor: colorScheme.primary.withValues(alpha: 0.1),
            trackShape: const RoundedRectSliderTrackShape(),
          ),
          child: Slider(
            value: animatedValue.clamp(widget.min, widget.max),
            min: widget.min,
            max: widget.max,
            divisions: widget.divisions,
            onChanged: (val) {
              if ((val - widget.value).abs() >
                  (widget.max - widget.min) / 100) {
                HapticFeedback.selectionClick();
              }
              widget.onChanged(val);
            },
          ),
        );
      },
    );
  }
}

class _NixThumbShape extends SliderComponentShape {
  final TextPainter labelPainter;
  final Color color;

  const _NixThumbShape({
    required this.labelPainter,
    required this.color,
  });

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) {
    return const Size(64, 32);
  }

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final Canvas canvas = context.canvas;

    final double curvedT = NixCurves.bouncing.transform(
      activationAnimation.value.clamp(0.0, 1.0),
    );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final thumbWidth = this.labelPainter.width + 24;
    const thumbHeight = 22.0;

    final scale = 1.0 + (curvedT * 0.15);
    final width = thumbWidth * scale;
    final height = thumbHeight * scale;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width, height: height),
      const Radius.circular(100),
    );
    canvas.drawRRect(rrect, paint);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    this.labelPainter.paint(
      canvas,
      Offset(-this.labelPainter.width / 2, -this.labelPainter.height / 2),
    );
    canvas.restore();
  }
}
