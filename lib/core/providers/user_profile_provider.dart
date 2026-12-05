import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_constants.dart';

/// Manages the user's persisted nickname across Onboarding, Home, and Settings.
class UserNameNotifier extends Notifier<String?> {
  @override
  String? build() {
    _load();
    return null;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppConstants.userNameKey);
    if (saved != null && saved.isNotEmpty && saved != state) {
      state = saved;
    }
  }

  Future<void> setName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    state = trimmed;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.userNameKey, trimmed);
  }
}

final userNameProvider = NotifierProvider<UserNameNotifier, String?>(
  UserNameNotifier.new,
);
