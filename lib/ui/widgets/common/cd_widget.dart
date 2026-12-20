import 'package:material_ui/material_ui.dart';
import 'dart:math' as math;
import 'package:nix/core/motion.dart';

enum CDCoverState { closed, halfOpen, fullDisc }

class NixCustomizableCDWidget extends StatelessWidget {
  final Widget? discImage; // Optional
  final Widget coverImage;
  final double rotationAngle;
  final CDCoverState state;
  final double size;
  final String? seedId;
  final bool splitWhenHalfOpen;
  final bool isSpinning;
  final bool resetRotation;
  final double rotateSpeed;
  final VoidCallback? onTap;
  final bool enableMotion;

  const NixCustomizableCDWidget({
    super.key,
    this.discImage,
    required this.coverImage,
    this.rotationAngle = 0,
    this.state = CDCoverState.closed,
    this.size = 300,
    this.seedId,
    this.splitWhenHalfOpen = false,
    this.isSpinning = false,
    this.resetRotation = false,
    this.rotateSpeed = 1.0,
    this.onTap,
    this.enableMotion = true,
  });

  @override
  Widget build(BuildContext context) {
    final Widget jewelCaseShell = RepaintBoundary(
      child: IgnorePointer(
        ignoring: state == CDCoverState.fullDisc,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(4, 4),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Positioned.fill(child: coverImage),
                const Positioned.fill(child: _TextureOverlay(type: 'cover')),
              ],
            ),
          ),
        ),
      ),
    );

    final Widget coverLayer = !enableMotion
        ? jewelCaseShell
        : SingleMotionBuilder(
            value: (splitWhenHalfOpen && state == CDCoverState.halfOpen)
                ? -0.28
                : 0.0,
            motion: NixSprings.artworkMorph,
            builder: (context, coverSlide, child) {
              return FractionalTranslation(
                translation: Offset(coverSlide, 0),
                child: child,
              );
            },
            child: SingleMotionBuilder(
              value: state == CDCoverState.fullDisc ? 0.0 : 1.0,
              motion: NixSprings.effectsDefault,
              builder: (context, coverOpacity, child) {
                final clamped = coverOpacity.clamp(0.0, 1.0);
                return Opacity(
                  opacity: clamped >= 0.999 ? 1.0 : clamped,
                  child: child,
                );
              },
              child: SingleMotionBuilder(
                value: state == CDCoverState.fullDisc ? 0.8 : 1.0,
                motion: NixSprings.artworkMorph,
                builder: (context, coverScale, child) {
                  return Transform.scale(scale: coverScale, child: child);
                },
                child: jewelCaseShell,
              ),
            ),
          );

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            // CD Disc Layer: omit hidden disc clip/shaders on static closed cards
            if (enableMotion || state != CDCoverState.closed)
              SingleMotionBuilder(
                value: state == CDCoverState.halfOpen
                    ? (splitWhenHalfOpen ? 0.28 : 0.55)
                    : (state == CDCoverState.closed ? -2 / size : 0.0),
                motion: NixSprings.artworkMorph,
                builder: (context, slideFraction, child) {
                  final double shadowAlpha = state == CDCoverState.fullDisc
                      ? 0.28
                      : (((slideFraction.abs() - 0.02) / 0.26).clamp(0.0, 1.0) *
                            0.28);
                  return FractionalTranslation(
                    translation: Offset(slideFraction, 0),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: shadowAlpha > 0.001
                            ? [
                                BoxShadow(
                                  color: Colors.black.withValues(
                                    alpha: shadowAlpha,
                                  ),
                                  blurRadius: 16,
                                  spreadRadius: 2,
                                  offset: const Offset(6, 6),
                                ),
                              ]
                            : const [],
                      ),
                      child: child,
                    ),
                  );
                },
                child: SingleMotionBuilder(
                  value: state == CDCoverState.fullDisc ? 1.0 : 0.94,
                  motion: NixSprings.artworkMorph,
                  builder: (context, discScale, child) {
                    return Transform.scale(scale: discScale, child: child);
                  },
                  child: _SpinningDiscWrapper(
                    isSpinning: isSpinning,
                    resetRotation: resetRotation,
                    rotateSpeed: rotateSpeed,
                    baseRotationOffset: rotationAngle,
                    child: RepaintBoundary(
                      child: _DiscWithTexture(
                        size: size,
                        image: discImage,
                        seedId: seedId,
                      ),
                    ),
                  ),
                ),
              ),

            // Cover Layer (Jewel Case)
            coverLayer,
          ],
        ),
      ),
    );
  }
}

class _DiscWithTexture extends StatelessWidget {
  final double size;
  final Widget? image;
  final String? seedId;

  const _DiscWithTexture({required this.size, this.image, this.seedId});

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _DonutClip(size * 0.16 / 1.8),
      child: Stack(
        alignment: Alignment.center,
        children: [
          ClipOval(
            child: SizedBox(
              width: size,
              height: size,
              child: image ?? Container(color: const Color(0xFFD1D5DB)),
            ),
          ),
          // Rainbow & Specular Light Overlay
          _TextureOverlay(type: 'cd', size: size, seedId: seedId),

          // Outer Grooves Ring Line
          Container(
            width: size * 0.88,
            height: size * 0.88,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
                width: 1.0,
              ),
            ),
          ),

          // Dark textured inner ring to simulate real CD clamp area
          Container(
            width: size * 0.36,
            height: size * 0.36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.15),
              border: Border.all(
                color: Colors.black.withValues(alpha: 0.45),
                width: size * 0.08,
              ),
            ),
          ),
          // Transparent plastic clamp ring bevel
          Container(
            width: size * 0.22,
            height: size * 0.22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.5),
                width: 2.0,
              ),
            ),
          ),
          // Small clear lip directly around the inner transparent hole
          Container(
            width: size * 0.15 + 4,
            height: size * 0.15 + 4,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.7),
                width: 2.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DonutClip extends CustomClipper<Path> {
  final double holeRadius;

  _DonutClip(this.holeRadius);

  @override
  Path getClip(Size size) {
    final path = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final holePath = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width / 2, size.height / 2),
          radius: holeRadius,
        ),
      );
    return Path.combine(PathOperation.difference, path, holePath);
  }

  @override
  bool shouldReclip(_DonutClip oldClipper) =>
      holeRadius != oldClipper.holeRadius;
}

class _TextureOverlay extends StatelessWidget {
  final String type;
  final double? size;
  final String? seedId;

  const _TextureOverlay({required this.type, this.size, this.seedId});

  @override
  Widget build(BuildContext context) {
    if (type == 'cd') {
      final random = math.Random(seedId?.hashCode ?? 0);
      final rotation = seedId != null ? random.nextDouble() * math.pi * 2 : 0.0;

      final overlayGradient = SweepGradient(
        colors: [
          Colors.white.withValues(alpha: 0.55),
          Colors.black.withValues(alpha: 0.1),
          Colors.white.withValues(alpha: 0.65),
          Colors.black.withValues(alpha: 0.1),
          Colors.white.withValues(alpha: 0.55),
        ],
        stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
        transform: GradientRotation(rotation),
      );

      return IgnorePointer(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: overlayGradient,
          ),
        ),
      );
    } else {
      // Jewel Case Plastic Texture Overlay
      return IgnorePointer(
        child: Stack(
          children: [
            // Glass sheen gradient
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.white.withValues(alpha: 0.35),
                    Colors.white.withValues(alpha: 0.05),
                    Colors.black.withValues(alpha: 0.12),
                  ],
                  stops: const [0.0, 0.4, 1.0],
                ),
              ),
            ),
            // Left Hinge Plastic Ridge
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 14,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.25),
                      Colors.white.withValues(alpha: 0.2),
                      Colors.black.withValues(alpha: 0.1),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
  }
}

class _SpinningDiscWrapper extends StatefulWidget {
  final Widget child;
  final bool isSpinning;
  final bool resetRotation;
  final double rotateSpeed;
  final double baseRotationOffset;

  const _SpinningDiscWrapper({
    required this.child,
    required this.isSpinning,
    this.resetRotation = false,
    this.rotateSpeed = 1.0,
    this.baseRotationOffset = 0,
  });

  @override
  State<_SpinningDiscWrapper> createState() => _SpinningDiscWrapperState();
}

class _SpinningDiscWrapperState extends State<_SpinningDiscWrapper>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  AnimationController _ensureController() {
    if (_controller != null) return _controller!;
    final effectiveSpeed = widget.rotateSpeed <= 0 ? 0.1 : widget.rotateSpeed;
    return _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (80000 ~/ effectiveSpeed)),
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.isSpinning && widget.rotateSpeed > 0) {
      _ensureController().repeat();
    }
  }

  @override
  void didUpdateWidget(covariant _SpinningDiscWrapper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rotateSpeed != oldWidget.rotateSpeed) {
      final effectiveSpeed = widget.rotateSpeed <= 0 ? 0.1 : widget.rotateSpeed;
      if (widget.isSpinning && widget.rotateSpeed > 0) {
        final c = _ensureController();
        c.duration = Duration(milliseconds: (80000 ~/ effectiveSpeed));
        c.repeat();
      } else if (_controller != null) {
        _controller!.duration = Duration(
          milliseconds: (80000 ~/ effectiveSpeed),
        );
        if (widget.resetRotation) {
          _safeAnimateBack();
        } else {
          _safeStop();
        }
      }
    } else if (widget.isSpinning != oldWidget.isSpinning) {
      if (widget.isSpinning && widget.rotateSpeed > 0) {
        _ensureController().repeat();
      } else if (_controller != null) {
        if (widget.resetRotation) {
          _safeAnimateBack();
        } else {
          _safeStop();
        }
      }
    } else if (!widget.isSpinning &&
        widget.resetRotation &&
        !oldWidget.resetRotation &&
        _controller != null) {
      _safeAnimateBack();
    }
  }

  void _safeAnimateBack() {
    final c = _controller;
    if (c != null && c.value > 0.0 && c.value < 1.0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          c.animateWithMotion(
            NixSprings.smooth,
            target: c.value > 0.5 ? 1.0 : 0.0,
          );
        }
      });
    }
  }

  void _safeStop() {
    final c = _controller;
    if (c == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        c.stop();
      }
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    if (c == null) {
      if (widget.baseRotationOffset == 0) return widget.child;
      return Transform.rotate(
        angle: widget.baseRotationOffset * (math.pi / 180),
        child: widget.child,
      );
    }
    return AnimatedBuilder(
      animation: c,
      builder: (context, child) {
        return Transform.rotate(
          angle:
              widget.baseRotationOffset * (math.pi / 180) +
              (c.value * 2 * math.pi),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
