import 'package:app_learning_language/core/design_system/components/app_environment_switch_chip.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'environment chip shows language and chevron and responds to tap',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AppEnvironmentSwitchChip(
                label: 'EN Tiếng Anh',
                isChinese: false,
                onPressed: () => taps++,
              ),
            ),
          ),
        ),
      );

      expect(find.text('EN Tiếng Anh'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down), findsOneWidget);
      expect(
        tester.getSize(find.byType(AppEnvironmentSwitchChip)).height,
        greaterThanOrEqualTo(48),
      );
      await tester.tap(find.byType(AppEnvironmentSwitchChip));
      expect(taps, 1);
    },
  );
}
