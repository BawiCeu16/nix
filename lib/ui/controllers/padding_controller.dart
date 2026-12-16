import 'package:material_ui/material_ui.dart';

/// A utility controller for calculating dynamic padding across UI lists and carousels.
/// Can be used anywhere in the app to apply consistent spacing rules based on item indices.
class PaddingController {
  /// Calculates dynamic horizontal padding for items in a horizontal list.
  ///
  /// - First item (`index == 0`) gets [outer] left padding and [inner] right padding.
  /// - Last item (`index == length - 1`) gets 0.0 left padding and [outer] right padding.
  /// - Items in between get 0.0 left padding and [inner] right padding so total spacing between items is [inner].
  static EdgeInsets getHorizontalListPadding({
    required int index,
    required int length,
    double outer = 12.0,
    double inner = 8.0,
  }) {
    final double left = (index == 0) ? outer : 0.0;
    final double right = (index == length - 1) ? outer : inner;
    return EdgeInsets.only(left: left, right: right);
  }

  /// Alias for [getHorizontalListPadding].
  static EdgeInsets horizontal({
    required int index,
    required int length,
    double outer = 12.0,
    double inner = 8.0,
  }) => getHorizontalListPadding(
    index: index,
    length: length,
    outer: outer,
    inner: inner,
  );

  /// Calculates dynamic vertical padding for items in a vertical list.
  ///
  /// - First item (`index == 0`) gets [outer] top padding and [inner] bottom padding.
  /// - Last item (`index == length - 1`) gets 0.0 top padding and [outer] bottom padding.
  /// - Items in between get 0.0 top padding and [inner] bottom padding so total spacing between items is [inner].
  static EdgeInsets getVerticalListPadding({
    required int index,
    required int length,
    double outer = 12.0,
    double inner = 8.0,
  }) {
    final double top = (index == 0) ? outer : 0.0;
    final double bottom = (index == length - 1) ? outer : inner;
    return EdgeInsets.only(top: top, bottom: bottom);
  }

  /// Alias for [getVerticalListPadding].
  static EdgeInsets vertical({
    required int index,
    required int length,
    double outer = 12.0,
    double inner = 8.0,
  }) => getVerticalListPadding(
    index: index,
    length: length,
    outer: outer,
    inner: inner,
  );

  /// Calculates dynamic padding for items in a list along a given [axis].
  static EdgeInsets getListPadding({
    required int index,
    required int length,
    Axis axis = Axis.horizontal,
    double outer = 12.0,
    double inner = 8.0,
  }) {
    if (axis == Axis.vertical) {
      return getVerticalListPadding(
        index: index,
        length: length,
        outer: outer,
        inner: inner,
      );
    }
    return getHorizontalListPadding(
      index: index,
      length: length,
      outer: outer,
      inner: inner,
    );
  }

  /// Alias for [getListPadding].
  static EdgeInsets listPadding({
    required int index,
    required int length,
    Axis axis = Axis.horizontal,
    double outer = 12.0,
    double inner = 8.0,
  }) => getListPadding(
    index: index,
    length: length,
    axis: axis,
    outer: outer,
    inner: inner,
  );

  /// Returns the leading padding math double (left for horizontal, top for vertical).
  static double getLeadingPadding({required int index, double outer = 12.0}) {
    return (index == 0) ? outer : 0.0;
  }

  /// Returns the trailing padding math double (right for horizontal, bottom for vertical).
  static double getTrailingPadding({
    required int index,
    required int length,
    double outer = 12.0,
    double inner = 8.0,
  }) {
    return (index == length - 1) ? outer : inner;
  }

  /// Returns whether the viewport height is in a compact landscape band.
  static bool isCompactHeight(
    BuildContext context, {
    double threshold = 500.0,
  }) {
    return MediaQuery.sizeOf(context).height < threshold;
  }

  /// Calculates symmetric horizontal inset so content stays at most
  /// [maxContentWidth] wide on large screens while preserving [minPadding].
  static double centeredHorizontalInset({
    required double availableWidth,
    double maxContentWidth = 840.0,
    double minPadding = 16.0,
  }) {
    final double extra = (availableWidth - maxContentWidth) / 2.0;
    return extra > minPadding ? extra : minPadding;
  }

  /// Returns symmetric horizontal [EdgeInsets] using [centeredHorizontalInset],
  /// with optional [top] and [bottom] padding.
  static EdgeInsets centeredHorizontalPadding({
    required double availableWidth,
    double maxContentWidth = 840.0,
    double minPadding = 16.0,
    double top = 0.0,
    double bottom = 0.0,
  }) {
    final double horizontal = centeredHorizontalInset(
      availableWidth: availableWidth,
      maxContentWidth: maxContentWidth,
      minPadding: minPadding,
    );
    return EdgeInsets.fromLTRB(horizontal, top, horizontal, bottom);
  }

  /// Wraps a scrollable page body with horizontal/cutout [SafeArea] (keeping
  /// vertical control with slivers/spacers) and computes centered horizontal
  /// padding capped at [maxContentWidth].
  static Widget centeredResponsiveBody({
    required Widget Function(BuildContext context, EdgeInsets padding) builder,
    double maxContentWidth = 840.0,
    double minPadding = 16.0,
    double top = 0.0,
    double bottom = 0.0,
  }) {
    return SafeArea(
      top: false,
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final EdgeInsets padding = centeredHorizontalPadding(
            availableWidth: constraints.maxWidth,
            maxContentWidth: maxContentWidth,
            minPadding: minPadding,
            top: top,
            bottom: bottom,
          );
          return builder(context, padding);
        },
      ),
    );
  }
}
