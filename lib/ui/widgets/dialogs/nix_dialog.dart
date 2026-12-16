import 'package:material_ui/material_ui.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:nix/core/motion.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/models/settings/artwork_quality.dart';

class NixDialog extends StatelessWidget {
  final String? title;
  final String? subtitle;
  final int? trackId;
  final CrossAxisAlignment titleAlignment;
  final List<Widget> children;

  const NixDialog({
    super.key,
    this.title,
    this.subtitle,
    this.trackId,
    this.titleAlignment = CrossAxisAlignment.center,
    required this.children,
  });

  static Future<T?> show<T>({
    required BuildContext context,
    String? title,
    String? subtitle,
    int? trackId,
    CrossAxisAlignment titleAlignment = CrossAxisAlignment.center,
    bool useRootNavigator = true,
    required List<Widget> children,
  }) {
    return Navigator.of(context, rootNavigator: useRootNavigator).push<T>(
      _NixDialogRoute<T>(
        barrierDismissible: true,
        barrierLabel: MaterialLocalizations.of(
          context,
        ).modalBarrierDismissLabel,
        pageBuilder: (context, anim1, anim2) {
          return NixDialog(
            title: title,
            subtitle: subtitle,
            trackId: trackId,
            titleAlignment: titleAlignment,
            children: children,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final isLandscape = size.width > size.height || size.height < 500;

    // Available vertical height subtracting software keyboard insets
    final double availableHeight = (size.height - viewInsets.bottom).clamp(
      0.0,
      double.infinity,
    );
    final bool isKeyboardActive = viewInsets.bottom > 0;
    final bool isConstrained = isLandscape && (availableHeight < 240);

    // Responsive artwork size and margins for tight landscape keyboard bounds
    final double artSize = isConstrained ? 36.0 : (isLandscape ? 48.0 : 68.0);

    final double verticalMargin = isKeyboardActive
        ? (availableHeight < 150 ? 4.0 : 8.0)
        : 16.0;
    final double horizontalMargin = isConstrained ? 16.0 : 24.0;

    final double targetMaxHeight = isKeyboardActive
        ? (availableHeight - (verticalMargin * 2))
        : (size.height * 0.85);
    final double maxDialogHeight = targetMaxHeight.clamp(
      isKeyboardActive ? 0.0 : 240.0,
      700.0,
    );

    final Widget card = RepaintBoundary(
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: horizontalMargin,
          vertical: verticalMargin,
        ),
        constraints: BoxConstraints(maxWidth: 400, maxHeight: maxDialogHeight),
        child: Material(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: NixDialogScope(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        isConstrained ? 8 : 16,
                        16,
                        isConstrained ? 6 : 12,
                      ),
                      child: Row(
                        children: [
                          if (trackId != null) ...[
                            SizedBox(
                              width: artSize,
                              height: artSize,
                              child: NixArtwork(
                                id: trackId!,
                                type: ArtworkType.AUDIO,
                                borderRadius: BorderRadius.circular(
                                  isConstrained ? 8 : (isLandscape ? 12 : 16),
                                ),
                                width: artSize,
                                height: artSize,
                                quality: NixArtworkQuality.medium,
                              ),
                            ),
                            SizedBox(width: isConstrained ? 10 : 16),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: titleAlignment,
                              children: [
                                Text(
                                  title!,
                                  textAlign:
                                      titleAlignment ==
                                          CrossAxisAlignment.center
                                      ? TextAlign.center
                                      : TextAlign.start,
                                  style:
                                      (isConstrained
                                              ? textTheme.titleMedium
                                              : textTheme.titleLarge)
                                          ?.copyWith(
                                            fontWeight: FontWeight.w500,
                                            color: colorScheme.onSurface,
                                          ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (subtitle != null)
                                  Text(
                                    subtitle!,
                                    textAlign:
                                        titleAlignment ==
                                            CrossAxisAlignment.center
                                        ? TextAlign.center
                                        : TextAlign.start,
                                    style:
                                        (isConstrained
                                                ? textTheme.bodySmall
                                                : textTheme.bodyMedium)
                                            ?.copyWith(
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      title != null ? 0 : (isConstrained ? 8 : 12),
                      12,
                      isConstrained ? 8 : 12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: children,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    return PopScope(
      canPop: true,
      child: SafeArea(
        child: isKeyboardActive
            ? AnimatedPadding(
                padding: viewInsets,
                duration: NixDurations.fast,
                curve: NixCurves.expressiveDecelerated,
                child: Center(child: card),
              )
            : Center(child: card),
      ),
    );
  }
}

/// Scope marker indicating descendants are rendered inside a [NixDialog] modal
/// so embedded segmented lists skip redundant staggered appear animations.
class NixDialogScope extends InheritedWidget {
  const NixDialogScope({super.key, required super.child});

  static bool of(BuildContext context) {
    return context.getInheritedWidgetOfExactType<NixDialogScope>() != null;
  }

  @override
  bool updateShouldNotify(NixDialogScope oldWidget) => false;
}

class _NixDialogRoute<T> extends RawDialogRoute<T> {
  _NixDialogRoute({
    required super.pageBuilder,
    required super.barrierDismissible,
    required super.barrierLabel,
  }) : super(
         barrierColor: const Color(0x80000000),
         transitionDuration: NixDurations.fast,
       );

  CurvedAnimation? _scaleCurve;
  CurvedAnimation? _fadeCurve;
  Animation<double>? _scaleAnimation;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 130);

  void _ensureAnimations(Animation<double> animation) {
    if (_scaleCurve?.parent == animation) return;
    _scaleCurve?.dispose();
    _fadeCurve?.dispose();
    _scaleCurve = CurvedAnimation(
      parent: animation,
      curve: NixCurves.expressiveDecelerated,
      reverseCurve: NixCurves.expressiveAccelerated,
    );
    _fadeCurve = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.0, 0.72, curve: NixCurves.expressiveAccelerated),
      reverseCurve: NixCurves.expressiveAccelerated,
    );
    _scaleAnimation = Tween<double>(
      begin: 0.92,
      end: 1.0,
    ).animate(_scaleCurve!);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    _ensureAnimations(animation);
    return FadeTransition(
      opacity: _fadeCurve!,
      child: ScaleTransition(scale: _scaleAnimation!, child: child),
    );
  }

  @override
  void dispose() {
    _scaleCurve?.dispose();
    _fadeCurve?.dispose();
    super.dispose();
  }
}
