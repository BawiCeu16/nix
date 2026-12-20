import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

class WillPopProvider with ChangeNotifier {
  bool Function()? _popper;
  bool _isDisposed = false;

  /// Gets the currently registered back-button handler.
  bool Function()? get handler => _popper;

  /// Registers the active back-button handler.
  void registerPopper(bool Function()? value) {
    if (_isDisposed || _popper == value) return;
    _popper = value;
    _notifySafely();
  }

  /// Unregisters [value] only if it is still the active handler.
  void unregisterPopper(bool Function() value) {
    if (_isDisposed || !identical(_popper, value)) return;
    _popper = null;
    _notifySafely();
  }

  void _notifySafely() {
    if (_isDisposed) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) {
          notifyListeners();
        }
      });
      return;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _popper = null;
    super.dispose();
  }
}
