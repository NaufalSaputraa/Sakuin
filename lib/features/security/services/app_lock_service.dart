import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/constants/app_constants.dart';

class AppLockService {
  final FlutterSecureStorage _secureStorage;
  final LocalAuthentication _localAuth;

  AppLockService({
    FlutterSecureStorage? secureStorage,
    LocalAuthentication? localAuth,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _localAuth = localAuth ?? LocalAuthentication();

  static String hashPin(String pin) {
    final bytes = utf8.encode('sakuin_pin_v1:$pin');
    return sha256.convert(bytes).toString();
  }

  Future<bool> isLockEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.appLockEnabledKey) ?? false;
  }

  Future<bool> isBiometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(AppConstants.appLockBiometricKey) ?? false;
  }

  Future<void> setPin(String pin) async {
    final hash = hashPin(pin);
    await _secureStorage.write(
      key: AppConstants.appLockPinHashKey,
      value: hash,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.appLockEnabledKey, true);
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _secureStorage.read(key: AppConstants.appLockPinHashKey);
    if (stored == null || stored.isEmpty) return false;
    return stored == hashPin(pin);
  }

  Future<void> disableLock() async {
    await _secureStorage.delete(key: AppConstants.appLockPinHashKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.appLockEnabledKey, false);
    await prefs.setBool(AppConstants.appLockBiometricKey, false);
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.appLockBiometricKey, enabled);
  }

  Future<bool> canUseBiometric() async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return false;
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      return canCheck || isSupported;
    } catch (e) {
      debugPrint('[AppLockService] canUseBiometric error: $e');
      return false;
    }
  }

  Future<bool> authenticateWithBiometric(String reason) async {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return false;
    try {
      return await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
      );
    } catch (e) {
      debugPrint('[AppLockService] authenticateWithBiometric error: $e');
      return false;
    }
  }
}
