import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';

class NavigationScreenController extends ChangeNotifier {
  static const int homeTabIndex = 0;

  int _selectedIndex = homeTabIndex;
  int get selectedIndex => _selectedIndex;

  late final AnimationController animation;
  double? bottom;
  bool _isPlayerOpen = false;
  bool get isPlayerOpen => _isPlayerOpen;
  bool _lastCanExitApp = true;
  bool _canExitSyncScheduled = false;

  final List<GlobalKey<NavigatorState>> navigatorKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  late final List<_TabCanPopListenable> _tabCanPopListenables = List.generate(
    navigatorKeys.length,
    (index) => _TabCanPopListenable(() => _canTabHandleBack(index)),
  );

  late final List<_TabRouteBackObserver> _tabObservers = List.generate(
    navigatorKeys.length,
    (index) => _TabRouteBackObserver(
      canPopNotifier: _tabCanPopListenables[index],
      onStackChanged: index == homeTabIndex ? _scheduleCanExitAppSync : null,
    ),
  );

  CurrentMusicProvider? _musicProvider;
  late final VoidCallback _playbackListener;
  ModalRoute<dynamic>? _rootRoute;
  Animation<double>? _rootSecondaryAnimation;
  bool _syncScheduled = false;
  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  void init(TickerProvider vsync, BuildContext context) {
    animation = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 500),
      upperBound: 2.1,
      lowerBound: -0.1,
      value: 0.0,
    );

    animation.addListener(() {
      if (_isDisposed) return;
      final bool isOpen = animation.value > 0.01;
      if (isOpen != _isPlayerOpen) {
        _isPlayerOpen = isOpen;
        _syncTabBackGates();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isDisposed) {
            notifyListeners();
          }
        });
      }
    });

    _musicProvider = context.read<CurrentMusicProvider>();
    _playbackListener = () {
      if (_musicProvider != null) {
        _onPlaybackChanged(_musicProvider!);
      }
    };
    _musicProvider!.addListener(_playbackListener);
  }

  void initController(TickerProvider vsync, BuildContext context) =>
      init(vsync, context);

  void didChangeDependencies(BuildContext context) {
    if (_isDisposed) return;
    final newProvider = Provider.of<CurrentMusicProvider>(
      context,
      listen: false,
    );
    if (_musicProvider != newProvider) {
      _musicProvider?.removeListener(_playbackListener);
      _musicProvider = newProvider;
      _musicProvider?.addListener(_playbackListener);
    }
    _attachRootRoute(ModalRoute.of(context));
  }

  /// Subscribes to root route currentness changes so tab back gates stay in
  /// sync when root dialogs/overlays are pushed or dismissed.
  void syncRouteState(BuildContext context) {
    if (_isDisposed) return;
    ModalRoute.isCurrentOf(context);
    _attachRootRoute(ModalRoute.of(context));
    _syncTabBackGates();
  }

  void _attachRootRoute(ModalRoute<dynamic>? route) {
    if (_rootRoute == route) return;
    _rootSecondaryAnimation?.removeStatusListener(
      _onRootSecondaryAnimationStatusChanged,
    );
    _rootRoute = route;
    _rootSecondaryAnimation = route?.secondaryAnimation;
    _rootSecondaryAnimation?.addStatusListener(
      _onRootSecondaryAnimationStatusChanged,
    );
    _syncTabBackGates();
  }

  void _detachRootRoute() {
    _rootSecondaryAnimation?.removeStatusListener(
      _onRootSecondaryAnimationStatusChanged,
    );
    _rootSecondaryAnimation = null;
    _rootRoute = null;
  }

  void _onRootSecondaryAnimationStatusChanged(AnimationStatus _) {
    _syncTabBackGates();
  }

  /// Whether the app is at the root of the Home tab with no overlays, expanded
  /// player, or pushed nested routes, allowing the system back gesture to exit
  /// (and enabling Android predictive back-to-launcher).
  bool get canExitApp {
    if (_isDisposed) return true;
    if (_selectedIndex != homeTabIndex) return false;
    if (_rootRoute != null &&
        (!_rootRoute!.isCurrent || !_rootRoute!.isFirst)) {
      return false;
    }
    if (animation.value > 0.01 || _isPlayerOpen) return false;
    if (navigatorKeys[homeTabIndex].currentState?.canPop() ?? false) {
      return false;
    }
    return true;
  }

  void _scheduleCanExitAppSync() {
    if (_isDisposed) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_canExitSyncScheduled) return;
      _canExitSyncScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _canExitSyncScheduled = false;
        _notifyCanExitAppIfChanged();
      });
      return;
    }
    _notifyCanExitAppIfChanged();
  }

  void _notifyCanExitAppIfChanged() {
    if (_isDisposed) return;
    final bool current = canExitApp;
    if (current != _lastCanExitApp) {
      _lastCanExitApp = current;
      notifyListeners();
    }
  }

  bool _canTabHandleBack(int index) {
    if (_isDisposed) return false;
    if (index != _selectedIndex) return false;
    if (_rootRoute != null && !_rootRoute!.isCurrent) return false;
    if (animation.value > 0.01 || _isPlayerOpen) return false;
    return true;
  }

  void _syncTabBackGates() {
    if (_isDisposed) return;
    _lastCanExitApp = canExitApp;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_syncScheduled) return;
      _syncScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _syncScheduled = false;
        _notifyTabBackGates();
      });
      return;
    }
    _notifyTabBackGates();
  }

  void _notifyTabBackGates() {
    if (_isDisposed) return;
    for (final listenable in _tabCanPopListenables) {
      listenable.notifyIfChanged();
    }
  }

  void _onPlaybackChanged(CurrentMusicProvider provider) {
    if (_isDisposed) return;
    if (provider.currentTrack != null && animation.value < 0.0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed && animation.value < 0.0) {
          animation.value = 0.0;
        }
      });
    } else if (provider.currentTrack == null && animation.value > 0.0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed &&
            (_musicProvider?.currentTrack == null) &&
            animation.value > 0.0) {
          animation.value = 0.0;
        }
      });
    }
  }

  void setSelectedIndex(int index) {
    if (_selectedIndex != index) {
      _selectedIndex = index;
      _syncTabBackGates();
      notifyListeners();
    }
  }

  void updateBottomInset(BuildContext context) {
    if (_isDisposed) return;
    double? newBottom = MediaQuery.viewPaddingOf(context).bottom;
    if (newBottom == 0) newBottom = null;
    if (bottom != newBottom) {
      bottom = newBottom;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) {
          notifyListeners();
        }
      });
    }
  }

  Future<void> handlePopInvoked({
    required bool didPop,
    required BuildContext context,
    required WillPopProvider willPop,
  }) async {
    if (_isDisposed || !context.mounted) return;
    debugPrint(
      "NavigationScreenController: handlePopInvoked. didPop: $didPop, handler isNull: ${willPop.handler == null}",
    );
    if (didPop) return;

    // 1. Handle dialogs or pages pushed on top of the root navigator first.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      debugPrint(
        "NavigationScreenController: popping top route on root navigator",
      );
      await Navigator.of(context, rootNavigator: true).maybePop();
      return;
    }

    // 2. Ask the provider if the player is open and needs to be closed.
    final canPopApp = willPop.handler != null ? willPop.handler!() : true;
    debugPrint("NavigationScreenController: canPopApp: $canPopApp");
    if (!canPopApp) return;

    // 3. If player is closed, check if the current tab has a page to go back to.
    final currentNavigator = navigatorKeys[_selectedIndex].currentState;
    if (currentNavigator != null && currentNavigator.canPop()) {
      final handled = await currentNavigator.maybePop();
      if (handled) return;
    }

    // 4. If at the root of a non-Home tab, return to the Home tab.
    if (_selectedIndex != homeTabIndex) {
      FocusManager.instance.primaryFocus?.unfocus();
      setSelectedIndex(homeTabIndex);
      return;
    }

    // 5. If at the root of the Home tab and player is closed, allow app to close.
    SystemNavigator.pop();
  }

  Widget buildTabNavigator({
    required BuildContext context,
    required int index,
    required Widget page,
  }) {
    return Navigator(
      key: navigatorKeys[index],
      observers: [_tabObservers[index]],
      onGenerateRoute: (settings) {
        return MaterialPageRoute(
          builder: (context) => page,
          settings: settings,
        );
      },
    );
  }

  void disposeController([BuildContext? context]) {
    if (_isDisposed) return;
    _isDisposed = true;
    _detachRootRoute();
    _musicProvider?.removeListener(_playbackListener);
    _musicProvider = null;
    for (final observer in _tabObservers) {
      observer.dispose();
    }
    for (final listenable in _tabCanPopListenables) {
      listenable.dispose();
    }
    animation.dispose();
  }

  @override
  void dispose() {
    disposeController();
    super.dispose();
  }
}

/// Live [ValueListenable] reporting whether routes pushed in a tab navigator
/// may handle predictive back gestures right now.
class _TabCanPopListenable extends ChangeNotifier
    implements ValueListenable<bool> {
  _TabCanPopListenable(this._evaluate);

  final bool Function() _evaluate;
  bool _lastNotifiedValue = false;

  @override
  bool get value => _evaluate();

  void notifyIfChanged() {
    final bool current = value;
    if (current != _lastNotifiedValue) {
      _lastNotifiedValue = current;
      notifyListeners();
    }
  }
}

/// Attaches a shared [PopEntry] to pushed routes inside a tab [Navigator] so
/// predictive back gestures cannot bypass root dialogs, overlays, or the open
/// NowPlaying sheet.
class _TabRouteBackObserver extends NavigatorObserver {
  _TabRouteBackObserver({
    required this.canPopNotifier,
    this.onStackChanged,
  });

  final ValueListenable<bool> canPopNotifier;
  final VoidCallback? onStackChanged;
  final Map<ModalRoute<dynamic>, _TabRoutePopEntry> _entries = {};

  void _attach(Route<dynamic>? route) {
    if (route is! ModalRoute<dynamic> || _entries.containsKey(route)) return;
    final entry = _TabRoutePopEntry(canPopNotifier: canPopNotifier);
    _entries[route] = entry;
    route.registerPopEntry(entry);
  }

  void _detach(Route<dynamic>? route) {
    if (route is! ModalRoute<dynamic>) return;
    final entry = _entries.remove(route);
    if (entry != null) {
      route.unregisterPopEntry(entry);
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) {
      _attach(route);
      onStackChanged?.call();
    }
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _detach(oldRoute);
    if (newRoute != null && !newRoute.isFirst) {
      _attach(newRoute);
    }
    onStackChanged?.call();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _detach(route);
    onStackChanged?.call();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _detach(route);
    onStackChanged?.call();
  }

  void dispose() {
    for (final mapEntry in _entries.entries.toList()) {
      if (mapEntry.key.navigator != null) {
        mapEntry.key.unregisterPopEntry(mapEntry.value);
      }
    }
    _entries.clear();
  }
}

class _TabRoutePopEntry extends PopEntry<Object?> {
  _TabRoutePopEntry({required this.canPopNotifier});

  @override
  final ValueListenable<bool> canPopNotifier;

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {}
}
