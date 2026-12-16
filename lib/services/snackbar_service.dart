import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

enum NixSnackBarType { success, error, info, warning }

class SnackBarService {
  static T? _maybeRead<T>(BuildContext context) {
    try {
      return Provider.of<T>(context, listen: false);
    } on ProviderNotFoundException {
      return null;
    }
  }

  static NixSnackBarController show(
    BuildContext context,
    String message, {
    NixSnackBarType type = NixSnackBarType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    final settings = _maybeRead<SettingsProvider>(context);
    final music = _maybeRead<CurrentMusicProvider>(context);

    final effectivePosition =
        position ??
        (settings?.snackbarPosition == SnackBarPosition.top
            ? NixSnackBarPosition.top
            : NixSnackBarPosition.bottom);

    final bool showMiniPlayer = music?.showMiniPlayer ?? false;
    final Size size = MediaQuery.sizeOf(context);
    final bool isLandscape = size.width > size.height;

    final EdgeInsets margin = effectivePosition == NixSnackBarPosition.top
        ? const EdgeInsets.only(top: 20.0, left: 16.0, right: 16.0)
        : EdgeInsets.only(
            bottom: showMiniPlayer
                ? (isLandscape ? 96.0 : 100.0)
                : (isLandscape ? 20.0 : 32.0),
            left: 16.0,
            right: 16.0,
          );

    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    final Widget icon;
    Color? backgroundColor;
    Color? textColor;
    Color? actionColor;

    switch (type) {
      case NixSnackBarType.success:
        icon = Icon(
          FlutterRemix.checkbox_circle_fill,
          color: isDark ? colorScheme.primary : colorScheme.inversePrimary,
        );
        break;
      case NixSnackBarType.error:
        backgroundColor = colorScheme.errorContainer;
        textColor = colorScheme.onErrorContainer;
        actionColor = colorScheme.error;
        icon = Icon(FlutterRemix.error_warning_fill, color: colorScheme.error);
        break;
      case NixSnackBarType.warning:
        icon = const Icon(FlutterRemix.alert_fill, color: Colors.amberAccent);
        break;
      case NixSnackBarType.info:
        icon = const Icon(FlutterRemix.information_fill);
        break;
    }

    return NixSnackBar.show(
      context,
      message: message,
      icon: icon,
      actionLabel: actionLabel,
      onAction: onAction,
      action: actionLabel == null ? trailing : null,
      duration: duration,
      position: effectivePosition,
      maxWidth: 480.0,
      backgroundColor: backgroundColor,
      textColor: textColor,
      actionColor: actionColor,
      margin: margin,
      onDismissed: onDismissed,
    );
  }

  static NixSnackBarController success(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return show(
      context,
      message,
      type: NixSnackBarType.success,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }

  static NixSnackBarController error(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return show(
      context,
      message,
      type: NixSnackBarType.error,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }

  static NixSnackBarController warning(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return show(
      context,
      message,
      type: NixSnackBarType.warning,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }

  static NixSnackBarController info(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return show(
      context,
      message,
      type: NixSnackBarType.info,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }

  static void dismiss({bool immediately = false}) {
    NixSnackBar.dismiss(immediately: immediately);
  }
}

extension SnackBarExtension on BuildContext {
  NixSnackBarController showSnackBar(
    String message, {
    NixSnackBarType type = NixSnackBarType.info,
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return SnackBarService.show(
      this,
      message,
      type: type,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }

  NixSnackBarController showSuccessSnackBar(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return SnackBarService.success(
      this,
      message,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }

  NixSnackBarController showErrorSnackBar(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return SnackBarService.error(
      this,
      message,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }

  NixSnackBarController showWarningSnackBar(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return SnackBarService.warning(
      this,
      message,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }

  NixSnackBarController showInfoSnackBar(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Widget? trailing,
    Duration duration = const Duration(seconds: 4),
    NixSnackBarPosition? position,
    VoidCallback? onDismissed,
  }) {
    return SnackBarService.info(
      this,
      message,
      actionLabel: actionLabel,
      onAction: onAction,
      trailing: trailing,
      duration: duration,
      position: position,
      onDismissed: onDismissed,
    );
  }
}
