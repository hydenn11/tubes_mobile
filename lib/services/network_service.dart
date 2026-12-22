import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';

class NetworkService {
  NetworkService._();
  static final NetworkService instance = NetworkService._();

  final Connectivity _connectivity = Connectivity();

  /// Digunakan khusus pada unit test untuk menyimulasikan perpindahan
  /// status Online <-> Offline secara deterministik.
  bool? debugOverrideOnline;

  bool _hasConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((r) => r != ConnectivityResult.none);
  }

  Future<bool> isOnline() async {
    if (debugOverrideOnline != null) {
      return debugOverrideOnline!;
    }
    try {
      final results = await _connectivity.checkConnectivity();
      return _hasConnection(results);
    } on MissingPluginException {
      return true;
    } catch (_) {
      return false;
    }
  }

  Stream<bool> get onOnlineStatusChanged {
    return _connectivity.onConnectivityChanged
        .map(_hasConnection)
        .distinct();
  }
}
