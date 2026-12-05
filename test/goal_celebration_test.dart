import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sakuin_app/features/goals/domain/goal_model.dart';
import 'package:sakuin_app/features/goals/presentation/widgets/goal_celebration_dialog.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    EasyLocalization.logger.enableLevels = [];
  });

  testWidgets('GoalCelebrationDialog renders celebratory content and goal info', (tester) async {
    final goal = GoalModel(
      id: 1,
      name: 'MacBook Pro M3',
      targetAmount: 25000000,
      currentAmount: 25000000,
      icon: '💻',
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => GoalCelebrationDialog.show(context, goal),
              child: const Text('Show Dialog'),
            ),
          ),
        ),
      ),
    );

    // Tap to show dialog
    await tester.tap(find.text('Show Dialog'));
    await tester.pumpAndSettle();

    // Verify dialog elements exist
    expect(find.byType(GoalCelebrationDialog), findsOneWidget);
    expect(find.text('💻'), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);

    // Tap dismiss
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    // Dialog should be dismissed
    expect(find.byType(GoalCelebrationDialog), findsNothing);
  });
}
