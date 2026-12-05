import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/sakuin_theme_colors.dart';
import '../../../core/theme/typography.dart';
import '../../../core/widgets/sakuin_glass_container.dart';
import '../providers/app_lock_provider.dart';

enum PinLockMode { unlock, setup, change }

class PinLockScreen extends ConsumerStatefulWidget {
  final PinLockMode mode;
  final VoidCallback? onCompleted;

  const PinLockScreen({
    super.key,
    required this.mode,
    this.onCompleted,
  });

  static Future<bool> showSetup(BuildContext context, {bool isChange = false}) async {
    final res = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => PinLockScreen(
          mode: isChange ? PinLockMode.change : PinLockMode.setup,
          onCompleted: () => Navigator.of(ctx).pop(true),
        ),
      ),
    );
    return res ?? false;
  }

  @override
  ConsumerState<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends ConsumerState<PinLockScreen> {
  String _pin = '';
  String? _firstPin;
  String? _errorText;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    if (widget.mode == PinLockMode.unlock) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _tryBiometric();
      });
    }
  }

  Future<void> _tryBiometric() async {
    final lockState = ref.read(appLockProvider);
    if (widget.mode != PinLockMode.unlock ||
        !lockState.isBiometricEnabled ||
        !lockState.canUseBiometric) {
      return;
    }
    await ref
        .read(appLockProvider.notifier)
        .authenticateBiometric('security.biometric_reason'.tr());
  }

  Future<void> _onDigitTap(String digit) async {
    if (_isBusy || _pin.length >= 6) return;
    await HapticFeedback.selectionClick();
    setState(() {
      _errorText = null;
      _pin += digit;
    });

    if (_pin.length == 6) {
      await _handleCompletePin();
    }
  }

  Future<void> _onBackspace() async {
    if (_isBusy || _pin.isEmpty) return;
    await HapticFeedback.selectionClick();
    setState(() {
      _errorText = null;
      _pin = _pin.substring(0, _pin.length - 1);
    });
  }

  Future<void> _handleCompletePin() async {
    setState(() => _isBusy = true);
    final notifier = ref.read(appLockProvider.notifier);

    if (widget.mode == PinLockMode.unlock) {
      final ok = await notifier.verifyAndUnlock(_pin);
      if (!mounted) return;
      if (!ok) {
        await HapticFeedback.heavyImpact();
        setState(() {
          _pin = '';
          _errorText = 'security.wrong_pin'.tr();
          _isBusy = false;
        });
      } else {
        widget.onCompleted?.call();
      }
      return;
    }

    // Setup or Change mode: 2-step confirmation
    if (_firstPin == null) {
      setState(() {
        _firstPin = _pin;
        _pin = '';
        _isBusy = false;
      });
      return;
    }

    if (_firstPin != _pin) {
      await HapticFeedback.heavyImpact();
      setState(() {
        _firstPin = null;
        _pin = '';
        _errorText = 'security.pin_mismatch'.tr();
        _isBusy = false;
      });
      return;
    }

    await notifier.setupPin(_pin);
    if (!mounted) return;
    setState(() => _isBusy = false);
    widget.onCompleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.sakuinColors;
    final lockState = ref.watch(appLockProvider);
    final showBiometric = widget.mode == PinLockMode.unlock &&
        lockState.isBiometricEnabled &&
        lockState.canUseBiometric;

    final String titleText;
    if (widget.mode == PinLockMode.unlock) {
      titleText = 'security.enter_pin'.tr();
    } else if (_firstPin == null) {
      titleText = 'security.create_pin'.tr();
    } else {
      titleText = 'security.confirm_pin'.tr();
    }

    return Scaffold(
      appBar: widget.mode == PinLockMode.unlock
          ? null
          : AppBar(
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.accentContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 36,
                  color: colors.accentOnContainer,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                titleText,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (idx) {
                  final filled = idx < _pin.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 16,
                    height: 16,
                    margin: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled
                          ? colors.accentPrimary
                          : colors.borderStrong,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 22,
                child: _errorText != null
                    ? Text(
                        _errorText!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.expense,
                          fontWeight: FontWeight.w600,
                        ),
                      )
                    : null,
              ),
              const Spacer(),
              _PinKeypad(
                onDigit: _onDigitTap,
                onBackspace: _onBackspace,
                showBiometric: showBiometric,
                onBiometric: _tryBiometric,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _PinKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool showBiometric;
  final VoidCallback onBiometric;

  const _PinKeypad({
    required this.onDigit,
    required this.onBackspace,
    required this.showBiometric,
    required this.onBiometric,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      children: [
        for (final row in rows) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: row
                .map((d) => _KeyButton(
                      label: d,
                      onTap: () => onDigit(d),
                    ))
                .toList(),
          ),
          const SizedBox(height: 12),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            SizedBox(
              width: 72,
              height: 60,
              child: showBiometric
                  ? IconButton(
                      onPressed: onBiometric,
                      tooltip: 'security.unlock_with_biometric'.tr(),
                      icon: Icon(
                        Icons.fingerprint_rounded,
                        size: 30,
                        color: theme.colorScheme.primary,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            _KeyButton(label: '0', onTap: () => onDigit('0')),
            SizedBox(
              width: 72,
              height: 60,
              child: IconButton(
                onPressed: onBackspace,
                icon: const Icon(Icons.backspace_outlined, size: 24),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeyButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _KeyButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(36),
      child: SakuinGlassContainer(
        borderRadius: 36,
        width: 72,
        height: 60,
        showShadow: false,
        child: Center(
          child: Text(
            label,
            style: SakuinTypography.numericStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: colors.textPrimary,
              display: true,
            ),
          ),
        ),
      ),
    );
  }
}
