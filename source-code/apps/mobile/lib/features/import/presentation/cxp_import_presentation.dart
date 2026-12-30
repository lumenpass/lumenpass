import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/routes.dart';
import '../../../core/repository/providers.dart';
import '../application/credential_exchange_controller.dart';
import 'cxp_import_sheet.dart';

final cxpPresentationObserverProvider = Provider<CxpPresentationObserver>((
  ref,
) {
  final observer = CxpPresentationObserver();
  ref.onDispose(observer.dispose);
  return observer;
});

/// Tracks actual route identities, including unnamed Home routes and modal exit
/// transitions. Database publication alone does not make an unlock route ready.
class CxpPresentationObserver extends NavigatorObserver with ChangeNotifier {
  final _routes = <Route<dynamic>>[];
  final _exiting = <TransitionRoute<dynamic>>{};
  final _shells = <Route<dynamic>>{};
  bool _queued = false;
  bool _disposed = false;

  Route<dynamic>? get top => _routes.lastOrNull;
  bool get settled =>
      _exiting.isEmpty &&
      (top is! TransitionRoute<dynamic> ||
          (top as TransitionRoute<dynamic>).animation?.status ==
              AnimationStatus.completed);
  bool get unlockedShellReady {
    if (!settled || top is! PageRoute<dynamic>) return false;
    // A Settings/detail page is still part of this unlocked session. Popups
    // remain blockers, and lock invalidation retires the old shell even if it
    // remains below the unlock/progress routes while the database reopens.
    for (final route in _routes.reversed) {
      if (route is! PageRoute<dynamic>) return false;
      if (_shells.contains(route)) return true;
    }
    return false;
  }

  void invalidateUnlockedShells() {
    _shells.clear();
    _changed();
  }

  void registerShell(Route<dynamic> route) {
    _shells.add(route);
    _changed();
  }

  void unregisterShell(Route<dynamic> route) {
    _shells.remove(route);
    _changed();
  }

  void _changed() {
    if (_disposed || _queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!_disposed) notifyListeners();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _watch(Route<dynamic> route) {
    if (route is TransitionRoute<dynamic>) {
      // The animation may not exist until Navigator has installed the route.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_disposed || !_routes.contains(route)) return;
        route.animation?.addStatusListener(_animationChanged);
        _changed();
      });
    }
    _changed();
  }

  void _animationChanged(AnimationStatus _) => _changed();

  void _retire(Route<dynamic> route) {
    if (route is TransitionRoute<dynamic>) {
      _exiting.add(route);
      route.completed.whenComplete(() {
        route.animation?.removeStatusListener(_animationChanged);
        _exiting.remove(route);
        _changed();
      });
    }
    _changed();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    _watch(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _retire(route);
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _retire(route);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (oldRoute != null) {
      _routes.remove(oldRoute);
      _retire(oldRoute);
    }
    if (newRoute != null) {
      _routes.insert(index < 0 ? _routes.length : index, newRoute);
      _watch(newRoute);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    for (final route in _routes.whereType<TransitionRoute<dynamic>>()) {
      route.animation?.removeStatusListener(_animationChanged);
    }
    super.dispose();
  }
}

/// Marks the whole unlocked shell, not a particular tab or a route name.
class CxpUnlockedShell extends ConsumerStatefulWidget {
  const CxpUnlockedShell({required this.child, super.key});
  final Widget child;
  @override
  ConsumerState<CxpUnlockedShell> createState() => _CxpUnlockedShellState();
}

class _CxpUnlockedShellState extends ConsumerState<CxpUnlockedShell> {
  Route<dynamic>? _route;
  late CxpPresentationObserver _observer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (identical(route, _route)) return;
    _observer = ref.read(cxpPresentationObserverProvider);
    if (_route != null) _observer.unregisterShell(_route!);
    _route = route;
    if (route != null) _observer.registerShell(route);
  }

  @override
  void dispose() {
    if (_route != null) _observer.unregisterShell(_route!);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// One app-level presentation owner. Events schedule a recheck after the frame;
/// route animation/completion notifications, rather than timers, release it.
class CxpImportPresentation extends ConsumerStatefulWidget {
  const CxpImportPresentation({
    required this.navigatorKey,
    required this.child,
    super.key,
  });
  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;
  @override
  ConsumerState<CxpImportPresentation> createState() =>
      _CxpImportPresentationState();
}

class _CxpImportPresentationState extends ConsumerState<CxpImportPresentation> {
  late final CxpPresentationObserver _observer;
  bool _queued = false;
  bool _open = false;
  int? _alertedVersion;
  int? _errorVersion;

  @override
  void initState() {
    super.initState();
    _observer = ref.read(cxpPresentationObserverProvider)
      ..addListener(_schedule);
    _schedule();
  }

  void _schedule() {
    if (!mounted || _queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (mounted) _present();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _present() {
    if (_open || !_observer.settled) return;
    final navigator = widget.navigatorKey.currentState;
    if (navigator == null || _observer.top == null) return;
    final controller = ref.read(cxpImportControllerProvider.notifier);
    controller.retryAfterUnlock();
    final state = ref.read(cxpImportControllerProvider);
    final openVault = ref.read(kdbxRepositoryProvider).hasOpenDatabase;
    Future<void> presentation;
    if (state.status == CxpImportStatus.failed) {
      if (_errorVersion == state.payloadVersion ||
          _observer.top is! PageRoute<dynamic> ||
          (openVault && !_observer.unlockedShellReady)) {
        return;
      }
      _errorVersion = state.payloadVersion;
      _open = true;
      presentation = showDialog<void>(
        context: navigator.overlay!.context,
        builder: (context) => AlertDialog(
          title: const Text('Import Failed'),
          content: Text(
            state.errorMessage ?? 'Could not import the credential transfer.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                if (controller.state.payloadVersion == state.payloadVersion) {
                  controller.dismiss();
                }
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else if (!openVault &&
        (state.status == CxpImportStatus.lockedNoVault ||
            state.status == CxpImportStatus.received)) {
      if (_alertedVersion == state.payloadVersion ||
          _observer.top?.settings.name == Routes.startup) {
        return;
      }
      _alertedVersion = state.payloadVersion;
      _open = true;
      final exporter = state.exporterName?.trim();
      final source = (exporter != null && exporter.isNotEmpty)
          ? exporter
          : '1Password';
      presentation = showDialog<void>(
        context: navigator.overlay!.context,
        builder: (context) => AlertDialog(
          title: const Text('Vault Locked'),
          content: Text(
            'Please unlock a vault to import your items from $source.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } else if (openVault &&
        _observer.unlockedShellReady &&
        state.status == CxpImportStatus.received) {
      _open = true;
      presentation = showCxpImportSheet(navigator.overlay!.context);
    } else {
      return;
    }
    presentation.whenComplete(() {
      // Dialog back/barrier dismissal is an acknowledgement too. Do not leave
      // a failed transfer blocking queued imports, or clear a newer transfer.
      if (mounted &&
          state.status == CxpImportStatus.failed &&
          controller.state.status == CxpImportStatus.failed &&
          controller.state.payloadVersion == state.payloadVersion) {
        controller.dismiss();
      }
      _open = false;
      _schedule();
    });
  }

  @override
  void dispose() {
    _observer.removeListener(_schedule);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(cxpImportControllerProvider, (_, next) => _schedule());
    ref.listen(activeDatabaseProvider, (_, next) {
      if (next == null) _observer.invalidateUnlockedShells();
      _schedule();
    });
    return widget.child;
  }
}
