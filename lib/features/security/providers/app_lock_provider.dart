import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/app_lock_service.dart';

class AppLockState {
  final bool isInitialized;
  final bool isEnabled;
  final bool isBiometricEnabled;
  final bool isLocked;
  final bool canUseBiometric;

  const AppLockState({
    this.isInitialized = false,
    this.isEnabled = false,
    this.isBiometricEnabled = false,
    this.isLocked = false,
    this.canUseBiometric = false,
  });

  AppLockState copyWith({
    bool? isInitialized,
    bool? isEnabled,
    bool? isBiometricEnabled,
    bool? isLocked,
    bool? canUseBiometric,
  }) {
    return AppLockState(
      isInitialized: isInitialized ?? this.isInitialized,
      isEnabled: isEnabled ?? this.isEnabled,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      isLocked: isLocked ?? this.isLocked,
      canUseBiometric: canUseBiometric ?? this.canUseBiometric,
    );
  }
}

final appLockServiceProvider = Provider<AppLockService>((ref) {
  return AppLockService();
});

class AppLockNotifier extends Notifier<AppLockState> {
  @override
  AppLockState build() => const AppLockState();

  Future<void> init() async {
    if (state.isInitialized) return;
    final service = ref.read(appLockServiceProvider);
    final enabled = await service.isLockEnabled();
    final biometric = await service.isBiometricEnabled();
    final canBio = await service.canUseBiometric();

    state = AppLockState(
      isInitialized: true,
      isEnabled: enabled,
      isBiometricEnabled: biometric,
      isLocked: enabled,
      canUseBiometric: canBio,
    );
  }

  void lock() {
    if (state.isEnabled) {
      state = state.copyWith(isLocked: true);
    }
  }

  void unlock() {
    state = state.copyWith(isLocked: false);
  }

  Future<bool> verifyAndUnlock(String pin) async {
    final ok = await ref.read(appLockServiceProvider).verifyPin(pin);
    if (ok) {
      state = state.copyWith(isLocked: false);
    }
    return ok;
  }

  Future<bool> authenticateBiometric(String reason) async {
    final ok = await ref
        .read(appLockServiceProvider)
        .authenticateWithBiometric(reason);
    if (ok) {
      state = state.copyWith(isLocked: false);
    }
    return ok;
  }

  Future<void> setupPin(String pin) async {
    await ref.read(appLockServiceProvider).setPin(pin);
    final canBio = await ref.read(appLockServiceProvider).canUseBiometric();
    state = state.copyWith(
      isEnabled: true,
      isLocked: false,
      canUseBiometric: canBio,
    );
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await ref.read(appLockServiceProvider).setBiometricEnabled(enabled);
    state = state.copyWith(isBiometricEnabled: enabled);
  }

  Future<void> disableLock() async {
    await ref.read(appLockServiceProvider).disableLock();
    state = state.copyWith(
      isEnabled: false,
      isBiometricEnabled: false,
      isLocked: false,
    );
  }
}

final appLockProvider = NotifierProvider<AppLockNotifier, AppLockState>(
  AppLockNotifier.new,
);
