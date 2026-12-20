import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';

class ConnectivityService {
  ConnectivityService({
    Connectivity? connectivity,
    this.checkInterval = const Duration(seconds: 3),
  }) : _connectivity = connectivity ?? Connectivity() {
    _controller = StreamController<bool>.broadcast(
      onListen: _startChecking,
      onCancel: _stopChecking,
    );
  }

  static const _lookupHost = 'example.com';
  static const _lookupTimeout = Duration(seconds: 3);

  final Connectivity _connectivity;
  final Duration checkInterval;
  late final StreamController<bool> _controller;
  StreamSubscription<List<ConnectivityResult>>? _networkSubscription;
  Timer? _timer;
  bool? _lastStatus;

  Stream<bool> get onStatusChanged => _controller.stream;

  Future<bool> isOnline() async {
    try {
      final result = await InternetAddress.lookup(
        _lookupHost,
      ).timeout(_lookupTimeout);
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _startChecking() {
    _networkSubscription = _connectivity.onConnectivityChanged.listen(
      (_) => _check(),
    );
    _timer = Timer.periodic(checkInterval, (_) => _check());
    _check();
  }

  void _stopChecking() {
    _networkSubscription?.cancel();
    _networkSubscription = null;
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _check() async {
    final online = await isOnline();
    if (online != _lastStatus) {
      _lastStatus = online;
      _controller.add(online);
    }
  }
}
