import 'package:app_learning_language/features/camera/presentation/pages/ai_camera_page.dart';
import 'package:app_learning_language/features/vocabulary/domain/vocabulary_draft_repository.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/vocabulary_result_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Widget app(Widget child) => MaterialApp(
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  );

  testWidgets(
    'runtime detection preserves separate candidate identity without fabricated confidence',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        app(
          AiCameraPage(
            languageCode: 'KO',
            runtimeDetections: const [
              CameraVisualDetection(
                id: 'one',
                label: 'mug',
                left: .1,
                top: .1,
                width: .3,
                height: .3,
              ),
              CameraVisualDetection(
                id: 'two',
                label: 'mug',
                left: .5,
                top: .5,
                width: .3,
                height: .3,
              ),
            ],
            runtimeImageWidth: 100,
            runtimeImageHeight: 100,
            onClose: () {},
            onRetake: () {},
            onCreateVocabulary: (_) {},
          ),
        ),
      );
      expect(find.byKey(const ValueKey('camera-object-one')), findsOneWidget);
      expect(find.byKey(const ValueKey('camera-object-two')), findsOneWidget);
      expect(find.textContaining('%'), findsNothing);
      expect(find.byType(Image), findsNothing);
    },
  );

  testWidgets('runtime draft shows real KO content and hides optional claims', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final draft = VocabularyDraftState(
      id: 'draft',
      status: 'READY',
      version: 1,
      generation: 1,
      environmentId: 'environment',
      language: 'KO',
      sourceRequestId: 'request',
      sourceCandidateId: 'candidate',
      sourceLabel: 'mug',
      sourceBox: const [.1, .1, .5, .5],
      duplicateCandidates: const [],
      content: const DraftContent(
        term: '머그컵',
        meaningVi: 'cốc có quai',
        exampleTarget: '이 머그컵은 탁자 위에 있습니다.',
        exampleVi: 'Cốc này ở trên bàn.',
        contentVersion: 1,
      ),
    );
    await tester.pumpWidget(
      app(
        VocabularyResultPage(
          preview: null,
          runtimeDraft: draft,
          onBack: () {},
          onFlashcard: () {},
          onSave: () {},
        ),
      ),
    );
    expect(find.text('머그컵'), findsOneWidget);
    expect(find.textContaining('Tiếng Hàn'), findsWidgets);
    expect(find.textContaining('%'), findsNothing);
    expect(find.byType(Image), findsNothing);
    final audio = tester.widget<IconButton>(
      find
          .ancestor(
            of: find.byIcon(Icons.volume_up_rounded).first,
            matching: find.byType(IconButton),
          )
          .first,
    );
    expect(audio.onPressed, isNull);
  });
}
