import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/features/camera/presentation/pages/ai_camera_page.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/vocabulary_result_page.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const visualStage = String.fromEnvironment('VISUAL_STAGE');
const rootKey = ValueKey('visual-root');

Future<void> capture(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await expectLater(
    find.byKey(rootKey),
    matchesGoldenFile('d7_visual/$visualStage/$name.png'),
  );
}

Widget frame(Widget child) => RepaintBoundary(
  key: rootKey,
  child: MaterialApp(
    theme: AppTheme.light,
    locale: const Locale('vi'),
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  ),
);

void main() {
  testWidgets('capture Camera and selected Detection previews', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      frame(
        AiCameraPage(
          languageCode: 'EN',
          onClose: () {},
          onCreateVocabulary: (_) {},
        ),
      ),
    );
    final laptop = find.byKey(const ValueKey('camera-object-laptop'));
    final cup = find.byKey(const ValueKey('camera-object-cup'));
    await tester.ensureVisible(laptop);
    await tester.tap(laptop);
    await tester.pumpAndSettle();
    await tester.ensureVisible(cup);
    await tester.tap(cup);
    await capture(tester, 'warmup');
    await capture(tester, 'camera_en');
    await tester.ensureVisible(laptop);
    await tester.tap(laptop);
    await capture(tester, 'detection_laptop_en');
  });

  testWidgets('capture Vocabulary Result preview', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      frame(
        VocabularyResultPage(
          preview: VocabularyPreviewFixtures.cupEnglish,
          onBack: () {},
          onFlashcard: () {},
        ),
      ),
    );
    await capture(tester, 'vocabulary_result_en');
  });
}
