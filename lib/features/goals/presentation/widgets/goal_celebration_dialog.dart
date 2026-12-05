import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../../../core/theme/color_schemes.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/goal_model.dart';

class GoalCelebrationDialog extends StatefulWidget {
  final GoalModel goal;

  const GoalCelebrationDialog({super.key, required this.goal});

  static Future<void> show(BuildContext context, GoalModel goal) {
    return showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => GoalCelebrationDialog(goal: goal),
    );
  }

  @override
  State<GoalCelebrationDialog> createState() => _GoalCelebrationDialogState();
}

class _GoalCelebrationDialogState extends State<GoalCelebrationDialog> {
  @override
  void initState() {
    super.initState();
    HapticFeedback.heavyImpact();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final celebrationColor = isDark ? SakuinColors.darkIncome : SakuinColors.lightIncome;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      backgroundColor: colorScheme.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Floating Confetti & Icon Stack
            Stack(
              alignment: Alignment.center,
              children: [
                // Confetti Particles (Animated)
                ...List.generate(6, (index) {
                  final emojis = ['✨', '🎊', '⭐', '🎈', '🎉', '🌟'];
                  const dist = 54.0;
                  final dx = dist * (index % 2 == 0 ? 1 : -1) * (0.6 + (index * 0.1));
                  final dy = dist * (index < 3 ? -1 : 1) * (0.6 + (index * 0.1));

                  return Transform.translate(
                    offset: Offset(dx, dy),
                    child: Text(
                      emojis[index],
                      style: const TextStyle(fontSize: 20),
                    )
                        .animate()
                        .scale(
                          begin: const Offset(0.2, 0.2),
                          end: const Offset(1.2, 1.2),
                          duration: 600.ms,
                          curve: Curves.easeOutBack,
                        )
                        .fadeIn(duration: 400.ms),
                  );
                }),

                // Central Trophy Container
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: celebrationColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: celebrationColor.withValues(alpha: 0.5),
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.goal.icon.isNotEmpty ? widget.goal.icon : '🏆',
                    style: const TextStyle(fontSize: 44),
                  ),
                )
                    .animate()
                    .scale(
                      begin: const Offset(0.4, 0.4),
                      end: const Offset(1.0, 1.0),
                      duration: 500.ms,
                      curve: Curves.elasticOut,
                    )
                    .shimmer(delay: 400.ms, duration: 1000.ms),
              ],
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              'goals.celebration_title'.tr(),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: celebrationColor,
              ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(delay: 200.ms, duration: 400.ms)
                .slideY(begin: 0.2, end: 0.0),
            const SizedBox(height: 10),

            // Body
            Text(
              'goals.celebration_body'.tr(namedArgs: {
                'name': widget.goal.name,
                'amount': RupiahFormatter.format(widget.goal.targetAmount),
              }),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            )
                .animate()
                .fadeIn(delay: 300.ms, duration: 400.ms),
            const SizedBox(height: 24),

            // Action Button
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: celebrationColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).pop();
                },
                child: Text(
                  'goals.celebration_button'.tr(),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            )
                .animate()
                .fadeIn(delay: 400.ms, duration: 300.ms)
                .slideY(begin: 0.2, end: 0.0),
          ],
        ),
      ),
    );
  }
}
