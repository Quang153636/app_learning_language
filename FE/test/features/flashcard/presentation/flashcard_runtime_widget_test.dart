import 'package:app_learning_language/features/flashcard/presentation/pages/flashcard_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('JA runtime badge does not claim English', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: FlashcardPage(
          languageCode: 'JA',
          cards: const [],
          initialObjectId: '',
          onClose: () {},
          runtime: FlashcardRuntimeView(
            cards: const [
              FlashcardDisplayData(
                objectId: 'q',
                languageCode: 'JA',
                word: '本',
                meaningVi: '',
              ),
            ],
            index: 0,
            revealed: false,
            busy: false,
            onReveal: () {},
            onRate: (_) {},
            onPrevious: () {},
            onNext: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Tiếng Nhật · JA'), findsOneWidget);
    expect(find.text('Tiếng Anh · JA'), findsNothing);
  });
  testWidgets('runtime front reveals only after accepted callback state', (
    tester,
  ) async {
    var reveals = 0;
    var ratings = 0;
    Future<void> render(bool revealed) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: FlashcardPage(
          languageCode: 'EN',
          cards: const [],
          initialObjectId: '',
          onClose: () {},
          runtime: FlashcardRuntimeView(
            cards: [
              FlashcardDisplayData(
                objectId: 'q1',
                languageCode: 'EN',
                word: 'Cup',
                meaningVi: revealed ? 'Cái cốc' : '',
              ),
            ],
            index: 0,
            revealed: revealed,
            busy: false,
            onReveal: () => reveals++,
            onRate: (_) => ratings++,
            onPrevious: () {},
            onNext: () {},
          ),
        ),
      ),
    );
    await render(false);
    expect(find.text('Cái cốc'), findsNothing);
    expect(find.text('·'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('flashcard-rating-remembered')));
    expect(ratings, 0);
    await tester.tap(find.text('Chạm thẻ để lật xem nghĩa'));
    expect(reveals, 1);
    expect(find.text('Cái cốc'), findsNothing);
    await render(true);
    expect(find.text('Cái cốc'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('flashcard-rating-remembered')));
    expect(ratings, 1);
  });
}
