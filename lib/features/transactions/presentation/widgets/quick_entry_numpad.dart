import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/theme/typography.dart';
import '../../../../core/widgets/sakuin_press_scale.dart';

const double customNumpadHeight = 276.0;

/// Keyboard-height-matched custom numpad with an inline calculator operator row
/// (`+ - × ÷ = C`) and `000` shorthand key for sub-3-second Rupiah entry.
class QuickEntryNumpad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final ValueChanged<String> onOperator;
  final VoidCallback onEquals;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final double height;

  const QuickEntryNumpad({
    super.key,
    required this.onDigit,
    required this.onOperator,
    required this.onEquals,
    required this.onBackspace,
    required this.onClear,
    this.height = customNumpadHeight,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;

    return SizedBox(
      key: const Key('quick_entry_numpad'),
      height: height,
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: Row(
              children: [
                _OperatorKey(label: '+', onTap: () => onOperator('+')),
                const SizedBox(width: 6),
                _OperatorKey(label: '-', onTap: () => onOperator('-')),
                const SizedBox(width: 6),
                _OperatorKey(label: '×', onTap: () => onOperator('*')),
                const SizedBox(width: 6),
                _OperatorKey(label: '÷', onTap: () => onOperator('/')),
                const SizedBox(width: 6),
                _OperatorKey(
                  label: '=',
                  onTap: onEquals,
                  backgroundColor: colors.accentContainer,
                  foregroundColor: colors.accentOnContainer,
                ),
                const SizedBox(width: 6),
                _OperatorKey(
                  label: 'C',
                  onTap: onClear,
                  foregroundColor: colors.expense,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Column(
              children: [
                _buildRow(['1', '2', '3']),
                const SizedBox(height: 6),
                _buildRow(['4', '5', '6']),
                const SizedBox(height: 6),
                _buildRow(['7', '8', '9']),
                const SizedBox(height: 6),
                Expanded(
                  child: Row(
                    children: [
                      Expanded(
                        child: _DigitKey(
                          label: '000',
                          fontSize: 16,
                          onTap: () => onDigit('000'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _DigitKey(
                          label: '0',
                          onTap: () => onDigit('0'),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: _BackspaceKey(
                          onTap: onBackspace,
                          onLongPress: onClear,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(List<String> digits) {
    return Expanded(
      child: Row(
        children: [
          for (var i = 0; i < digits.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: _DigitKey(
                label: digits[i],
                onTap: () => onDigit(digits[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OperatorKey extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const _OperatorKey({
    required this.label,
    required this.onTap,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    return Expanded(
      child: SakuinPressScale(
        pressedScale: 0.93,
        child: Material(
          color: backgroundColor ?? colors.bgSubtle,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              onTap();
            },
            borderRadius: BorderRadius.circular(10),
            child: Center(
              child: Text(
                label,
                style: SakuinTypography.numericStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: foregroundColor ?? colors.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DigitKey extends StatelessWidget {
  final String label;
  final double fontSize;
  final VoidCallback onTap;

  const _DigitKey({
    required this.label,
    required this.onTap,
    this.fontSize = 20,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    return SakuinPressScale(
      pressedScale: 0.93,
      child: Material(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.borderHairline, width: 1),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: SakuinTypography.numericStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: colors.textPrimary,
                display: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackspaceKey extends StatelessWidget {
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const _BackspaceKey({
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    return SakuinPressScale(
      pressedScale: 0.93,
      child: Material(
        color: colors.bgElevated,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: const Key('numpad_backspace'),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          onLongPress: () {
            HapticFeedback.mediumImpact();
            onLongPress();
          },
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.borderHairline, width: 1),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.backspace_outlined,
              size: 20,
              color: colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
