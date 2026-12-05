class AppConstants {
  static const String appName = 'Sakuin';
  static const String appVersion = '1.0.0';
  static const String deepLinkScheme = 'sakuin';

  // Wallets
  static const String defaultPhysicalWalletName = 'Cash';
  static const String defaultDigitalWalletName = 'Digital Wallet';

  // Currency
  static const String defaultCurrency = 'IDR';
  static const String currencySymbol = 'Rp';

  // Storage Keys
  static const String themeKey = 'sakuin_theme_mode';
  static const String localeKey = 'sakuin_locale_code';
  static const String hasCompletedOnboardingKey = 'sakuin_onboarding_done';
  static const String userNameKey = 'sakuin_user_name';

  // Theme / Appearance Keys
  static const String accentColorKey = 'sakuin_accent_color';
  static const String dynamicWallpaperKey = 'sakuin_dynamic_wallpaper';

  // Privacy, Alerts & Security Keys
  static const String hideBalanceKey = 'sakuin_hide_balance';
  static const String budgetAlertsKey = 'pref_budget_alerts';
  static const String appLockEnabledKey = 'sakuin_app_lock_enabled';
  static const String appLockBiometricKey = 'sakuin_app_lock_biometric';
  static const String appLockPinHashKey = 'sakuin_app_lock_pin_hash';
}
