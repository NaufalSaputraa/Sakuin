enum AiActionKind {
  createSmartRule,
  toggleSmartRule,
  deleteSmartRule,
  updateMonthlyBudget,
  createWallet,
  updateWalletBalance,
  createGoal,
  createDebt,
  createSubscription,
  setThemeMode,
  setAccentColor,
  setDynamicWallpaper,
  setLanguage,
  deleteLastTransaction;

  static AiActionKind? fromString(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toLowerCase().replaceAll('_', '');
    for (final kind in AiActionKind.values) {
      if (kind.name.toLowerCase() == normalized) return kind;
    }
    return null;
  }

  bool get isDestructive =>
      this == AiActionKind.deleteSmartRule ||
      this == AiActionKind.deleteLastTransaction;
}

class SakuinAiAction {
  const SakuinAiAction({
    required this.kind,
    required this.payload,
    required this.summary,
    this.requiresConfirmation = false,
  });

  final AiActionKind kind;
  final Map<String, dynamic> payload;
  final String summary;
  final bool requiresConfirmation;
}

class AiActionExecutionResult {
  const AiActionExecutionResult({
    required this.success,
    required this.message,
    this.pendingConfirmationAction,
  });

  final bool success;
  final String message;
  final SakuinAiAction? pendingConfirmationAction;
}
