import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';
import '../utils/currency_formatter.dart';

class HideBalanceNotifier extends Notifier<bool> {
  @override
  bool build() {
    _load();
    return false;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(AppConstants.hideBalanceKey) ?? false;
    if (saved != state) {
      state = saved;
    }
  }

  Future<void> toggle() async {
    await setHidden(!state);
  }

  Future<void> setHidden(bool hidden) async {
    state = hidden;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.hideBalanceKey, hidden);
  }
}

final hideBalanceProvider = NotifierProvider<HideBalanceNotifier, bool>(
  HideBalanceNotifier.new,
);

String formatPrivateRupiah(
  double amount, {
  required bool isHidden,
  bool compact = false,
}) {
  if (isHidden) return '••••••••';
  return compact ? RupiahFormatter.compact(amount) : RupiahFormatter.format(amount);
}
