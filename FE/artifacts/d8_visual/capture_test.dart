import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/features/flashcard/presentation/pages/flashcard_page.dart';
import 'package:app_learning_language/features/vocabulary/domain/library_repository.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/local_vocabulary_detail_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const visualStage = String.fromEnvironment('VISUAL_STAGE');
const rootKey = ValueKey('d8-visual-root');

Widget frame(Widget child) => RepaintBoundary(
  key: rootKey,
  child: MaterialApp(
    theme: AppTheme.light,
    debugShowCheckedModeBanner: false,
    locale: const Locale('vi'),
    localizationsDelegates: [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  ),
);

Future<void> capture(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await expectLater(
    find.byKey(rootKey),
    matchesGoldenFile('d8_visual/$visualStage/$name.png'),
  );
}

void main() {
  testWidgets('Vocabulary Detail baseline', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final detail = VocabularyDetail(
      item: LibraryItem(
        id: 'synthetic-item',
        environmentId: 'synthetic-environment',
        term: 'Cup',
        meaningVi: 'Cái cốc',
        exampleTarget: 'This is a cup.',
        exampleVi: 'Đây là một cái cốc.',
        status: LibraryStatus.learning,
        reviewDue: false,
        contentVersion: 2,
        materialVersion: 1,
        savedAt: DateTime.utc(2026),
      ),
      language: 'EN',
      etag: '"vocabulary-2"',
    );
    await tester.pumpWidget(
      frame(
        Scaffold(
          body: LocalVocabularyDetailContent(
            detail: detail,
            collections: const [
              LibraryCollection(
                id: 'synthetic-collection',
                name: 'Kitchen',
                version: 1,
                itemCount: 1,
              ),
            ],
            busy: false,
            onEdit: () {},
            onAdd: (_) {},
            onRemove: (_) {},
          ),
        ),
      ),
    );
    await capture(tester, 'vocabulary_detail_en');
  });

  testWidgets('Flashcard front and back baseline', (tester) async {
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Future<void> show(bool revealed) async {
      await tester.pumpWidget(
        frame(
          FlashcardPage(
            key: ValueKey('flashcard-$revealed'),
            languageCode: 'EN',
            cards: const [],
            initialObjectId: '',
            onClose: () {},
            runtime: FlashcardRuntimeView(
              cards: const [
                FlashcardDisplayData(
                  objectId: 'synthetic-item',
                  languageCode: 'EN',
                  word: 'Cup',
                  meaningVi: 'Cái cốc',
                  example: 'This is a cup.',
                  exampleTranslation: 'Đây là một cái cốc.',
                ),
              ],
              index: 0,
              revealed: revealed,
              busy: false,
              onReveal: () {},
              onRate: (_) {},
              onPrevious: () {},
              onNext: () {},
            ),
          ),
        ),
      );
    }

    await show(false);
    await capture(tester, 'flashcard_front_en');
    await show(true);
    await capture(tester, 'flashcard_back_en');
  });
}
