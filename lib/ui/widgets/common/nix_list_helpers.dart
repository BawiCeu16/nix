import 'package:material_ui/material_ui.dart';
import 'package:nix_design/nix_design.dart';

/// Groups items in a non-scrolling [NixListView] without redundant outer
/// container insets so edges align with enclosing page padding.
class NixGroupedSection extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final double gap;
  final bool? enableAppearAnimation;

  const NixGroupedSection({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.gap = NixListPhysics.itemGap,
    this.enableAppearAnimation,
  });

  @override
  Widget build(BuildContext context) {
    final bool shouldAnimate = enableAppearAnimation ?? false;
    return NixListView(
      enableContainer: false,
      padding: padding,
      gap: gap,
      outerItemRadius: 16.0,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      enableAppearAnimation: shouldAnimate,
      enableItemTransitions: shouldAnimate,
      transitionStyle: shouldAnimate
          ? NixListTransitionStyle.nix
          : NixListTransitionStyle.none,
      children: children,
    );
  }
}

/// Builds a standard Nix-styled action or navigation row using [NixListItem].
Widget buildNixCardItem(
  BuildContext context, {
  Key? key,
  required String title,
  String? subtitle,
  IconData? icon,
  Widget? leading,
  Widget? trailing,
  VoidCallback? onTap,
  VoidCallback? onLongPress,
  bool isActive = false,
  EdgeInsetsGeometry contentPadding = const EdgeInsets.symmetric(
    horizontal: 16.0,
    vertical: 12.0,
  ),
  NixSwipeAction? leftAction,
  NixSwipeAction? rightAction,
  NixSwipeDirection swipeDirection = NixSwipeDirection.disabled,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  final effectiveLeading =
      leading ??
      (icon != null
          ? Icon(
              icon,
              color: isActive
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
            )
          : null);

  return NixListItem(
    key: key,
    leading: effectiveLeading,
    title: Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
        color: isActive
            ? colorScheme.onPrimaryContainer
            : colorScheme.onSurface,
      ),
    ),
    subtitle: subtitle != null
        ? Text(
            subtitle,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              color: isActive
                  ? colorScheme.onPrimaryContainer.withValues(alpha: 0.8)
                  : colorScheme.onSurfaceVariant,
            ),
          )
        : null,
    trailing: trailing,
    onTap: onTap,
    onLongPress: onLongPress,
    isActive: isActive,
    backgroundColor: colorScheme.surface,
    activeBackgroundColor: colorScheme.primaryContainer,
    contentPadding: contentPadding,
    leftAction: leftAction,
    rightAction: rightAction,
    swipeDirection: swipeDirection,
    showEqualizerWhenPlaying: false,
  );
}

/// Builds a settings toggle row using [NixSwitchTile].
Widget buildNixSwitchTile(
  BuildContext context, {
  Key? key,
  required String title,
  String? subtitle,
  required IconData icon,
  required bool value,
  required ValueChanged<bool> onChanged,
}) {
  final colorScheme = Theme.of(context).colorScheme;
  return NixSwitchTile(
    key: key,
    title: Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w500,
        color: colorScheme.onSurface,
      ),
    ),
    subtitle: subtitle != null
        ? Text(
            subtitle,
            style: TextStyle(fontSize: 14, color: colorScheme.onSurfaceVariant),
          )
        : null,
    leading: Icon(icon, color: colorScheme.onSurfaceVariant),
    value: value,
    onChanged: onChanged,
    backgroundColor: colorScheme.surface,
  );
}

/// Reusable segmented single-choice option list for settings dialogs.
class NixRadioOptionList<T> extends StatelessWidget {
  final T groupValue;
  final List<T> values;
  final String Function(T value) labelBuilder;
  final ValueChanged<T> onSelected;
  final Color? activeColor;

  const NixRadioOptionList({
    super.key,
    required this.groupValue,
    required this.values,
    required this.labelBuilder,
    required this.onSelected,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return RadioGroup<T>(
      groupValue: groupValue,
      onChanged: (value) {
        if (value != null) {
          onSelected(value);
        }
      },
      child: NixGroupedSection(
        children: values.map((option) {
          final isSelected = option == groupValue;
          return buildNixCardItem(
            context,
            title: labelBuilder(option),
            isActive: isSelected,
            onTap: () => onSelected(option),
            trailing: IgnorePointer(
              child: Radio<T>(
                value: option,
                activeColor: activeColor ?? colorScheme.primary,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
