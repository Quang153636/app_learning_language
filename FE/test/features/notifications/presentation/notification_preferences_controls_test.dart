import 'package:app_learning_language/features/notifications/domain/notification_preferences_repository.dart';
import 'package:app_learning_language/features/notifications/presentation/notification_preferences_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'D12 Settings shows only two optional switches and waits for Backend',
    (tester) async {
      bool? learning;
      bool? community;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NotificationPreferencesControls(
              value: const NotificationPreferences(
                learningEnabled: false,
                communityEnabled: true,
                version: 2,
              ),
              busy: false,
              onLearningChanged: (value) => learning = value,
              onCommunityChanged: (value) => community = value,
            ),
          ),
        ),
      );
      expect(find.widgetWithText(SwitchListTile, 'Nhắc học'), findsOneWidget);
      expect(find.widgetWithText(SwitchListTile, 'Cộng đồng'), findsOneWidget);
      expect(find.byType(SwitchListTile), findsNWidgets(2));
      await tester.tap(find.widgetWithText(SwitchListTile, 'Nhắc học'));
      await tester.pump();
      expect(learning, isTrue);
      expect(community, isNull);
      final switchWidget = tester.widget<SwitchListTile>(
        find.widgetWithText(SwitchListTile, 'Nhắc học'),
      );
      expect(switchWidget.value, isFalse);
    },
  );

  testWidgets('pending N02 disables both toggles', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationPreferencesControls(
            value: const NotificationPreferences(
              learningEnabled: true,
              communityEnabled: false,
              version: 3,
            ),
            busy: true,
            onLearningChanged: (_) => fail('must be disabled'),
            onCommunityChanged: (_) => fail('must be disabled'),
          ),
        ),
      ),
    );
    for (final switchWidget in tester.widgetList<SwitchListTile>(
      find.byType(SwitchListTile),
    )) {
      expect(switchWidget.onChanged, isNull);
    }
  });
}
