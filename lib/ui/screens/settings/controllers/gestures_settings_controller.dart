import 'package:material_ui/material_ui.dart';
import 'package:nix/models/settings/timer_gesture.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';

class GesturesSettingsController extends ChangeNotifier {
  void showTrackSwipeActionDialog(
    BuildContext context,
    SettingsProvider settings,
  ) {
    NixDialog.show(
      context: context,
      title: 'Track Swipe Action',
      children: [
        NixRadioOptionList<TrackSwipeAction>(
          groupValue: settings.trackSwipeAction,
          values: TrackSwipeAction.values,
          labelBuilder: (action) =>
              action == TrackSwipeAction.none ? 'None' : 'Play / Play Next',
          onSelected: (action) {
            settings.setTrackSwipeAction(action);
            Navigator.of(context, rootNavigator: true).pop();
          },
        ),
      ],
    );
  }

  void showSnackBarPositionDialog(
    BuildContext context,
    SettingsProvider settings,
  ) {
    NixDialog.show(
      context: context,
      title: 'SnackBar Position',
      children: [
        NixRadioOptionList<SnackBarPosition>(
          groupValue: settings.snackbarPosition,
          values: SnackBarPosition.values,
          labelBuilder: (position) =>
              position == SnackBarPosition.top ? 'Top' : 'Bottom',
          onSelected: (position) {
            settings.setSnackbarPosition(position);
            Navigator.of(context, rootNavigator: true).pop();
          },
        ),
      ],
    );
  }

  void showTimerGestureDialog(BuildContext context, SettingsProvider settings) {
    NixDialog.show(
      context: context,
      title: 'Timer Interaction',
      children: [
        NixRadioOptionList<TimerGesture>(
          groupValue: settings.timerGesture,
          values: TimerGesture.values,
          labelBuilder: (gesture) =>
              gesture == TimerGesture.tap ? 'Tap' : 'Long Press',
          onSelected: (gesture) {
            settings.setTimerGesture(gesture);
            Navigator.of(context, rootNavigator: true).pop();
          },
        ),
      ],
    );
  }
}
