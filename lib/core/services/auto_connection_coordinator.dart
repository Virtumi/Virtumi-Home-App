import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:network_info_plus/network_info_plus.dart';

import '../../shared/models/app_settings.dart';
import '../../shared/providers/connection_mode_provider.dart';
import '../../shared/providers/data_providers.dart';
import '../../shared/providers/repository_providers.dart';
import '../auth/auth_providers.dart';
import 'network_segment.dart';

/// Switches [AppSettings.connectionMode] when automatic connection is on.
///
/// Runs after login, when the toggle is turned on, when the app returns from
/// the background, and when Wi-Fi/mobile connectivity changes. A manual choice
/// ([manualConnectionHoldProvider]) is kept until one of those later triggers.
class AutoConnectionCoordinator extends ConsumerStatefulWidget {
  const AutoConnectionCoordinator({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AutoConnectionCoordinator> createState() =>
      _AutoConnectionCoordinatorState();
}

class _AutoConnectionCoordinatorState
    extends ConsumerState<AutoConnectionCoordinator>
    with WidgetsBindingObserver {
  final Connectivity _connectivity = Connectivity();
  final NetworkInfo _networkInfo = NetworkInfo();
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  List<ConnectivityResult>? _lastConnectivity;
  var _wasInBackground = false;
  var _generation = 0;
  String? _trackedUserId;
  var _autoWasEnabled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_listenConnectivity());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _onSettings(ref.read(appSettingsProvider).value);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  Future<void> _listenConnectivity() async {
    final initial = await _connectivity.checkConnectivity();
    if (!mounted) return;
    _lastConnectivity = initial;
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final previous = _lastConnectivity;
      _lastConnectivity = results;
      if (previous == null || _sameConnectivity(previous, results)) return;
      ref.read(manualConnectionHoldProvider.notifier).release();
      unawaited(_evaluate());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Only `paused` means the app left the foreground. `inactive` (for example
    // the app switcher or Face ID) must not drop a manual choice.
    if (state == AppLifecycleState.paused) {
      _wasInBackground = true;
      return;
    }
    if (state == AppLifecycleState.resumed && _wasInBackground) {
      _wasInBackground = false;
      ref.read(manualConnectionHoldProvider.notifier).release();
      unawaited(_evaluate());
    }
  }

  void _onSettings(AppSettings? settings) {
    if (!mounted) return;
    final userId = ref.read(authUserIdProvider);
    if (userId == null || settings == null || settings.userId != userId) {
      _autoWasEnabled = false;
      return;
    }
    if (!settings.autoConnectionEnabled) {
      _autoWasEnabled = false;
      _trackedUserId = settings.userId;
      return;
    }

    final userChanged = _trackedUserId != settings.userId;
    final justEnabled = !_autoWasEnabled;
    _trackedUserId = settings.userId;
    _autoWasEnabled = true;
    if (!userChanged && !justEnabled) return;

    ref.read(manualConnectionHoldProvider.notifier).release();
    unawaited(_evaluate());
  }

  Future<void> _evaluate() async {
    final generation = ++_generation;
    final settings = await ref.read(appSettingsProvider.future);
    if (!_stillCurrent(generation)) return;

    final userId = ref.read(authUserIdProvider);
    if (userId == null ||
        settings == null ||
        settings.userId != userId ||
        !settings.autoConnectionEnabled ||
        ref.read(manualConnectionHoldProvider)) {
      return;
    }

    String? localIp;
    String? subnetMask;
    try {
      localIp = await _networkInfo.getWifiIP();
      subnetMask = await _networkInfo.getWifiSubmask();
    } catch (_) {
      localIp = null;
      subnetMask = null;
    }
    if (!_stillCurrent(generation) || ref.read(manualConnectionHoldProvider)) {
      return;
    }

    final List<String> deviceIps;
    try {
      deviceIps = await ref
          .read(smartHomeRepositoryProvider)
          .listDeviceIpAddresses();
    } catch (_) {
      return;
    }
    if (!_stillCurrent(generation) || ref.read(manualConnectionHoldProvider)) {
      return;
    }

    final latest = await ref.read(appSettingsProvider.future);
    if (!_stillCurrent(generation)) return;
    final currentUserId = ref.read(authUserIdProvider);
    if (latest == null ||
        currentUserId == null ||
        latest.userId != currentUserId ||
        !latest.autoConnectionEnabled ||
        ref.read(manualConnectionHoldProvider)) {
      return;
    }

    final mode = resolveAutoConnectionMode(
      localIp: localIp,
      subnetMask: subnetMask,
      deviceIps: deviceIps,
    );
    if (mode == latest.connectionMode) return;

    await ref.read(appSettingsRepositoryProvider).saveSettings(
          latest.copyWith(connectionMode: mode),
        );
    if (!_stillCurrent(generation)) return;
    ref.invalidate(appSettingsProvider);
    ref.invalidate(connectionAppSettingsProvider);
  }

  bool _stillCurrent(int generation) => mounted && generation == _generation;

  @override
  Widget build(BuildContext context) {
    ref.listen(appSettingsProvider, (previous, next) {
      next.whenData(_onSettings);
    });
    return widget.child;
  }
}

bool _sameConnectivity(List<ConnectivityResult> a, List<ConnectivityResult> b) {
  if (a.length != b.length) return false;
  final left = [for (final result in a) result.name]..sort();
  final right = [for (final result in b) result.name]..sort();
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) return false;
  }
  return true;
}
