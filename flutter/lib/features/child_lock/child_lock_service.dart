import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class ChildLockService extends ChangeNotifier {
  ChildLockService({
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  static const _pinStorageKey = 'child_lock_pin_hash';
  static const MethodChannel _platformChannel =
      MethodChannel('com.cate.academy/child_lock');
  static const double _defaultLockedVolumeLevel = 0.6;

  final FlutterSecureStorage _storage;
  String? _pinHash;
  bool _isChildModeEnabled = false;
  bool _initialized = false;

  bool get isChildModeEnabled => _isChildModeEnabled;
  bool get hasPin => _pinHash != null;
  bool get isInitialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) return;
    _pinHash = await _storage.read(key: _pinStorageKey);
    _initialized = true;
  }

  Future<void> setPin(String pin) async {
    final normalized = pin.trim();
    if (normalized.length != 4 || int.tryParse(normalized) == null) {
      throw ArgumentError('PIN must be a 4-digit number.');
    }
    _pinHash = _hashPin(normalized);
    await _storage.write(key: _pinStorageKey, value: _pinHash);
  }

  bool verifyPin(String pin) {
    if (_pinHash == null) return false;
    return _pinHash == _hashPin(pin.trim());
  }

  Future<void> enableChildMode() async {
    if (_isChildModeEnabled) return;
    _isChildModeEnabled = true;
    await _applyChildUIMode();
    await _enableNativeControls();
    notifyListeners();
  }

  Future<void> disableChildMode() async {
    if (!_isChildModeEnabled) return;
    _isChildModeEnabled = false;
    await _restoreUIMode();
    await _disableNativeControls();
    notifyListeners();
  }

  Future<void> _applyChildUIMode() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _restoreUIMode() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations(DeviceOrientation.values);
  }

  String _hashPin(String pin) {
    final keyData = utf8.encode(pin);
    final digest = sha256.convert(keyData);
    return digest.toString();
  }

  Future<void> _enableNativeControls() async {
    await _invokeNative('enableLockTask');
    await _invokeNative('lockVolume', {
      'level': _defaultLockedVolumeLevel,
    });
  }

  Future<void> _disableNativeControls() async {
    await _invokeNative('unlockVolume');
    await _invokeNative('disableLockTask');
  }

  Future<void> _invokeNative(String method, [dynamic arguments]) async {
    try {
      await _platformChannel.invokeMethod(method, arguments);
    } catch (error, stack) {
      debugPrint(
        'ChildLockService: platform call $method failed: $error\n$stack',
      );
    }
  }
}

