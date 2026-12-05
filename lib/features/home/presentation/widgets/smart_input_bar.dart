import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/sakuin_theme_colors.dart';
import '../../../../core/widgets/sakuin_glass_container.dart';
import '../../../../core/widgets/sakuin_press_scale.dart';

/// Unified Floating Liquid Glass Smart Capture Capsule (`R-10`).
///
/// Combines natural AI text entry, receipt OCR scan, voice input, and an
/// integrated `+` Numpad trigger in one floating pill.
class SmartInputBar extends StatelessWidget {
  final VoidCallback onTap;
  final VoidCallback? onCameraTap;
  final VoidCallback? onMicTap;
  final VoidCallback? onNumpadTap;
  final bool useBlur;

  const SmartInputBar({
    super.key,
    required this.onTap,
    this.onCameraTap,
    this.onMicTap,
    this.onNumpadTap,
    this.useBlur = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.sakuinColors;
    final textTheme = Theme.of(context).textTheme;

    return SakuinGlassContainer(
      key: const Key('smart_capture_capsule'),
      borderRadius: 28,
      blurSigma: useBlur ? 14.0 : 0.0,
      height: 56,
      padding: const EdgeInsets.only(left: 14, right: 6),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Row(
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    size: 20,
                    color: colors.accentPrimary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'input.placeholder'.tr(),
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5,
                        color: colors.textMuted,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onCameraTap != null)
            IconButton(
              tooltip: 'input.scan_tooltip'.tr(),
              constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.document_scanner_outlined,
                size: 20,
                color: colors.textSecondary,
              ),
              onPressed: onCameraTap,
            ),
          if (onMicTap != null)
            IconButton(
              tooltip: 'input.voice_tooltip'.tr(),
              constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
              padding: EdgeInsets.zero,
              icon: Icon(
                Icons.mic_none_rounded,
                size: 20,
                color: colors.textSecondary,
              ),
              onPressed: onMicTap,
            ),
          if (onNumpadTap != null) ...[
            const SizedBox(width: 4),
            SakuinPressScale(
              pressedScale: 0.92,
              child: Tooltip(
                message: 'input.numpad_tooltip'.tr(),
                child: Material(
                  color: colors.sealPrimary,
                  borderRadius: BorderRadius.circular(21),
                  child: InkWell(
                    key: const Key('smart_capture_numpad_btn'),
                    onTap: () {
                      HapticFeedback.lightImpact();
                      onNumpadTap!();
                    },
                    borderRadius: BorderRadius.circular(21),
                    child: SizedBox(
                      width: 42,
                      height: 42,
                      child: Icon(
                        Icons.add_rounded,
                        size: 22,
                        color: colors.sealOnPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
